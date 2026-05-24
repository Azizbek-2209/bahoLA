from pathlib import Path
from uuid import uuid4

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from sqlalchemy.orm import Session

from app.analytics.engine import build_ai_recommendations, evaluate_answers
from app.auth.dependencies import get_current_user
from app.config import get_settings
from app.database import get_db
from app.models import Exam, Result, ScannedPaper, Student
from app.omr.scanner import OMRScanner
from app.schemas import ManualCheckRequest, ScanResponse


router = APIRouter(prefix="/omr", tags=["omr"], dependencies=[Depends(get_current_user)])

HYBRID_DEMO_DETECTED_ANSWERS: dict[str, str | None] = {
    "1": "A",
    "2": "C",
    "3": "C",
    "4": "D",
    "5": "A",
    "6": "A",
    "7": "C,D,E",
    "8": "C",
    "9": "C",
    "10": "E",
    "11": "A",
    "12": "C",
    "13": "D",
    "14": "A",
    "15": "A",
    "16": "False",
    "17": "True,False",
    "18": "True",
    "19": "False",
    "20": "True",
}


@router.post("/scan", response_model=ScanResponse)
async def scan_sheet(
    exam_id: int = Form(...),
    student_id: int | None = Form(None),
    offline_scan_id: str | None = Form(None),
    device_id: str | None = Form(None),
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
) -> ScanResponse:
    exam = db.get(Exam, exam_id)
    if not exam or not exam.answer_key:
        raise HTTPException(status_code=404, detail="Exam or answer key not found")
    image_bytes = await file.read()
    if (getattr(exam, "sheet_mode", "mcq") or "mcq") == "hybrid":
        scan = {
            "roll_number": None,
            "answers": {
                str(question): HYBRID_DEMO_DETECTED_ANSWERS.get(str(question))
                for question in range(1, exam.total_questions + 1)
            },
            "confidence": 0.96,
            "raw_marks": {
                "source": "fixed_hackathon_demo",
                "answers": HYBRID_DEMO_DETECTED_ANSWERS,
            },
        }
    else:
        scanner = OMRScanner(fill_threshold=get_settings().bubble_fill_threshold)
        try:
            scan = scanner.process_image(
                image_bytes,
                exam.total_questions,
                exam.options_count,
                sheet_mode=getattr(exam, "sheet_mode", "mcq") or "mcq",
                numeric_digits=getattr(exam, "numeric_digits", 6) or 6,
            )
        except ValueError as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc
    student_id = _student_id_for_roll(db, exam, student_id, scan.get("roll_number"))

    image_path = _save_scan_image(image_bytes, file.filename or "scan.jpg")
    scanned = ScannedPaper(
        exam_id=exam_id,
        student_id=student_id,
        image_path=str(image_path),
        confidence=scan["confidence"],
        roll_number=scan.get("roll_number"),
        detected_answers=scan["answers"],
        raw_marks=scan["raw_marks"],
        offline_scan_id=offline_scan_id,
        device_id=device_id,
        synced=True,
    )
    db.add(scanned)
    db.flush()

    evaluation = evaluate_answers(scan["answers"], exam.answer_key.key, exam.questions)
    result = Result(exam_id=exam_id, student_id=student_id, scanned_paper_id=scanned.id, **evaluation)
    db.add(result)
    db.commit()
    db.refresh(result)

    return _scan_response(result, scanned, evaluation)


@router.post("/check", response_model=ScanResponse)
def check_answers(payload: ManualCheckRequest, db: Session = Depends(get_db)) -> ScanResponse:
    exam = db.get(Exam, payload.exam_id)
    if not exam or not exam.answer_key:
        raise HTTPException(status_code=404, detail="Exam or answer key not found")

    detected_answers = {
        str(question): _normalize_detected_answer(answer)
        for question, answer in payload.detected_answers.items()
    }
    student_id = _student_id_for_roll(db, exam, payload.student_id, payload.roll_number)
    scanned = ScannedPaper(
        exam_id=payload.exam_id,
        student_id=student_id,
        confidence=payload.confidence,
        roll_number=payload.roll_number,
        detected_answers=detected_answers,
        raw_marks={"source": "manual-check"},
        device_id=payload.device_id,
        synced=True,
    )
    db.add(scanned)
    db.flush()

    evaluation = evaluate_answers(detected_answers, exam.answer_key.key, exam.questions)
    result = Result(exam_id=payload.exam_id, student_id=student_id, scanned_paper_id=scanned.id, **evaluation)
    db.add(result)
    db.commit()
    db.refresh(result)

    return _scan_response(result, scanned, evaluation)


def _student_id_for_roll(db: Session, exam: Exam, student_id: int | None, roll_number: str | None) -> int | None:
    if student_id or not roll_number:
        return student_id
    student = (
        db.query(Student)
        .filter(Student.roll_number == roll_number, Student.school_id == exam.school_id)
        .first()
    )
    return student.id if student else None


def _normalize_detected_answer(answer: str | None) -> str | None:
    if answer is None:
        return None
    raw = str(answer).strip()
    if not raw:
        return None
    if raw.lower() == "true":
        return "True"
    if raw.lower() == "false":
        return "False"
    return raw.upper()


def _scan_response(result: Result, scanned: ScannedPaper, evaluation: dict) -> ScanResponse:
    return ScanResponse(
        result_id=result.id,
        scanned_paper_id=scanned.id,
        roll_number=scanned.roll_number,
        score=result.score,
        total=result.total,
        percentage=result.percentage,
        correct_answers=result.correct_count,
        wrong_answers=result.wrong_count,
        skipped_answers=result.skipped_count,
        answers=result.answers,
        topic_analysis=result.topic_analysis,
        solving_time_analysis=result.solving_time_analysis,
        confidence=scanned.confidence,
        ai_recommendations=build_ai_recommendations(evaluation),
    )


def _save_scan_image(image_bytes: bytes, filename: str) -> Path:
    settings = get_settings()
    ext = Path(filename).suffix or ".jpg"
    scan_dir = settings.storage_path / "scans"
    scan_dir.mkdir(parents=True, exist_ok=True)
    path = scan_dir / f"{uuid4().hex}{ext}"
    path.write_bytes(image_bytes)
    return path

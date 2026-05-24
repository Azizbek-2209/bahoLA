from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.analytics.engine import build_ai_recommendations, evaluate_answers
from app.auth.dependencies import get_current_user
from app.database import get_db
from app.models import Exam, Result, ScannedPaper, Student
from app.schemas import OfflineScanPayload


router = APIRouter(prefix="/sync", tags=["sync"], dependencies=[Depends(get_current_user)])


@router.post("/scans")
def sync_scans(payload: list[OfflineScanPayload], db: Session = Depends(get_db)) -> dict:
    synced: list[dict] = []
    for item in payload:
        existing = db.query(ScannedPaper).filter(ScannedPaper.offline_scan_id == item.offline_scan_id).first()
        if existing:
            synced.append({"offline_scan_id": item.offline_scan_id, "status": "already_synced", "scanned_paper_id": existing.id})
            continue
        exam = db.get(Exam, item.exam_id)
        if not exam or not exam.answer_key:
            raise HTTPException(status_code=404, detail=f"Exam {item.exam_id} or answer key not found")
        student_id = item.student_id
        if not student_id and item.roll_number:
            student = (
                db.query(Student)
                .filter(Student.roll_number == item.roll_number, Student.school_id == exam.school_id)
                .first()
            )
            student_id = student.id if student else None
        scanned = ScannedPaper(
            exam_id=item.exam_id,
            student_id=student_id,
            confidence=item.confidence,
            roll_number=item.roll_number,
            detected_answers=item.detected_answers,
            raw_marks={"source": "mobile-offline"},
            offline_scan_id=item.offline_scan_id,
            device_id=item.device_id,
            synced=True,
        )
        db.add(scanned)
        db.flush()
        evaluation = evaluate_answers(item.detected_answers, exam.answer_key.key, exam.questions)
        result = Result(exam_id=item.exam_id, student_id=student_id, scanned_paper_id=scanned.id, **evaluation)
        db.add(result)
        db.flush()
        synced.append(
            {
                "offline_scan_id": item.offline_scan_id,
                "status": "synced",
                "scanned_paper_id": scanned.id,
                "result_id": result.id,
                "percentage": evaluation["percentage"],
                "ai_recommendations": build_ai_recommendations(evaluation),
            }
        )
    db.commit()
    return {"synced": synced}

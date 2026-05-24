from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload

from app.ai.providers import generate_mcqs
from app.auth.dependencies import get_current_user
from app.database import get_db
from app.models import AnswerKey, Exam, Question, User
from app.schemas import ExamCreate, ExamRead, ExamSettingsUpdate, GenerateQuestionsRequest, GeneratedQuestionsResponse, QuestionCreate


router = APIRouter(prefix="/exams", tags=["exams"], dependencies=[Depends(get_current_user)])


def exam_to_read(exam: Exam) -> ExamRead:
    return ExamRead(
        id=exam.id,
        title=exam.title,
        subject=exam.subject,
        topic=exam.topic,
        grade=exam.grade,
        difficulty=exam.difficulty,
        total_questions=exam.total_questions,
        options_count=exam.options_count,
        sheet_mode=getattr(exam, "sheet_mode", "mcq") or "mcq",
        numeric_digits=getattr(exam, "numeric_digits", 6) or 6,
        duration_minutes=exam.duration_minutes,
        status=exam.status,
        questions=exam.questions,
        answer_key=exam.answer_key.key if exam.answer_key else {},
    )


@router.get("", response_model=list[ExamRead])
def list_exams(db: Session = Depends(get_db)) -> list[ExamRead]:
    exams = db.query(Exam).options(joinedload(Exam.questions), joinedload(Exam.answer_key)).order_by(Exam.created_at.desc()).all()
    return [exam_to_read(exam) for exam in exams]


@router.get("/{exam_id}", response_model=ExamRead)
def get_exam(exam_id: int, db: Session = Depends(get_db)) -> ExamRead:
    exam = db.query(Exam).options(joinedload(Exam.questions), joinedload(Exam.answer_key)).filter(Exam.id == exam_id).first()
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    return exam_to_read(exam)


@router.post("", response_model=ExamRead)
def create_exam(payload: ExamCreate, db: Session = Depends(get_db)) -> ExamRead:
    exam_data = payload.model_dump(exclude={"questions"})
    exam = Exam(**exam_data, status="ready" if payload.questions else "draft")
    db.add(exam)
    db.flush()
    answer_key: dict[str, str] = {}
    for index, item in enumerate(payload.questions, start=1):
        question = Question(exam_id=exam.id, **item.model_dump())
        db.add(question)
        answer_key[str(index)] = item.correct_option
    if answer_key:
        db.add(AnswerKey(exam_id=exam.id, key=answer_key))
    db.commit()
    db.refresh(exam)
    return get_exam(exam.id, db)


@router.post("/generate", response_model=GeneratedQuestionsResponse)
async def generate_questions(payload: GenerateQuestionsRequest) -> GeneratedQuestionsResponse:
    provider, questions = await generate_mcqs(payload)
    return GeneratedQuestionsResponse(provider=provider, questions=questions)


@router.post("/from-ai", response_model=ExamRead)
async def create_exam_from_ai(payload: ExamCreate, db: Session = Depends(get_db)) -> ExamRead:
    _provider, questions = await generate_mcqs(
        GenerateQuestionsRequest(
            subject=payload.subject,
            topic=payload.topic,
            grade=payload.grade,
            count=payload.total_questions,
            options_count=payload.options_count,
            difficulty=payload.difficulty,
        )
    )
    if payload.sheet_mode == "hybrid":
        questions = [
            question.model_copy(
                update={
                    "options": ["A", "B", "C", "D", "E"],
                    "correct_option": ["A", "B", "C", "D", "E"][index % 5],
                }
            )
            if index < 15
            else question.model_copy(
                update={
                    "text": f"{question.text} Decide whether the statement is true or false.",
                    "options": ["True", "False"],
                    "correct_option": "True" if index % 2 == 0 else "False",
                }
            )
            for index, question in enumerate(questions[:20])
        ]
    if payload.sheet_mode == "numeric":
        questions = [
            question.model_copy(
                update={
                    "text": f"{question.text} Enter the numeric answer.",
                    "options": ["Numeric response"],
                    "correct_option": str((index + 1) * 2),
                }
            )
            for index, question in enumerate(questions)
        ]
    if payload.sheet_mode == "true_false":
        questions = [
            question.model_copy(
                update={
                    "text": f"{question.text} Decide whether the statement is true or false.",
                    "options": ["True", "False"],
                    "correct_option": "True" if index % 2 == 0 else "False",
                }
            )
            for index, question in enumerate(questions)
        ]
    new_payload = payload.model_copy(update={"questions": questions})
    return create_exam(new_payload, db)


@router.put("/{exam_id}/answer-key")
def update_answer_key(exam_id: int, key: dict[str, str], db: Session = Depends(get_db)) -> dict:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    answer_key = db.query(AnswerKey).filter(AnswerKey.exam_id == exam_id).first()
    normalized = {str(k): _normalize_key_value(v) for k, v in key.items()}
    if answer_key:
        answer_key.key = normalized
    else:
        db.add(AnswerKey(exam_id=exam_id, key=normalized))
    exam.status = "ready"
    db.commit()
    return {"exam_id": exam_id, "answer_key": key}


@router.put("/{exam_id}/settings", response_model=ExamRead)
def update_exam_settings(exam_id: int, payload: ExamSettingsUpdate, db: Session = Depends(get_db)) -> ExamRead:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    data = payload.model_dump(exclude_none=True)
    for key, value in data.items():
        setattr(exam, key, value)
    db.commit()
    return get_exam(exam_id, db)


@router.post("/{exam_id}/questions")
def add_question(exam_id: int, payload: QuestionCreate, db: Session = Depends(get_db)) -> dict:
    if not db.get(Exam, exam_id):
        raise HTTPException(status_code=404, detail="Exam not found")
    question = Question(exam_id=exam_id, **payload.model_dump())
    db.add(question)
    db.commit()
    db.refresh(question)
    return {"id": question.id}


def _normalize_key_value(value: str) -> str:
    raw = str(value).strip()
    if raw.lower() == "true":
        return "True"
    if raw.lower() == "false":
        return "False"
    return raw.upper()

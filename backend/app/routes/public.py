from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.database import get_db
from app.exports.reports import result_rows
from app.models import Exam


router = APIRouter(prefix="/public", tags=["public"])


@router.get("/reports/exams/{exam_id}")
def public_exam_report(exam_id: int, db: Session = Depends(get_db)) -> dict:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    rows = result_rows(db, exam_id)
    return {
        "exam": {
            "id": exam.id,
            "title": exam.title,
            "subject": exam.subject,
            "topic": exam.topic,
            "total_questions": exam.total_questions,
        },
        "results": rows,
    }

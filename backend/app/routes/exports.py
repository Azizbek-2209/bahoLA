from fastapi import APIRouter, Depends, HTTPException, Response
from sqlalchemy.orm import Session

from app.auth.dependencies import get_current_user
from app.database import get_db
from app.exports.reports import csv_report, excel_report, pdf_report
from app.models import Exam, School
from app.omr.sheet_generator import build_omr_sheet_pdf


router = APIRouter(prefix="/exports", tags=["exports"], dependencies=[Depends(get_current_user)])


@router.get("/exams/{exam_id}/csv")
def export_csv(exam_id: int, db: Session = Depends(get_db)) -> Response:
    content = csv_report(db, exam_id)
    return Response(content=content, media_type="text/csv", headers={"Content-Disposition": f"attachment; filename=exam_{exam_id}_results.csv"})


@router.get("/exams/{exam_id}/excel")
def export_excel(exam_id: int, db: Session = Depends(get_db)) -> Response:
    content = excel_report(db, exam_id)
    return Response(
        content=content,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": f"attachment; filename=exam_{exam_id}_results.xlsx"},
    )


@router.get("/exams/{exam_id}/pdf")
def export_pdf(exam_id: int, db: Session = Depends(get_db)) -> Response:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    return Response(
        content=pdf_report(db, exam),
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename=exam_{exam_id}_report.pdf"},
    )


@router.post("/exams/{exam_id}/share")
def create_share_links(exam_id: int, db: Session = Depends(get_db)) -> dict:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    return {
        "exam_id": exam_id,
        "student_portal": f"http://127.0.0.1:8000/public/reports/exams/{exam_id}",
        "pdf": f"http://127.0.0.1:8000/exports/exams/{exam_id}/pdf",
        "excel": f"http://127.0.0.1:8000/exports/exams/{exam_id}/excel",
        "csv": f"http://127.0.0.1:8000/exports/exams/{exam_id}/csv",
        "channels": ["email", "parent portal", "web link"],
    }


@router.get("/exams/{exam_id}/omr-sheet")
def export_omr_sheet(exam_id: int, pages: int | None = None, language: str = "en", db: Session = Depends(get_db)) -> Response:
    exam = db.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Exam not found")
    school = db.get(School, exam.school_id)
    content = build_omr_sheet_pdf(
        exam_id=exam.id,
        title=exam.title,
        school_name=school.name if school else "School",
        subject=exam.subject,
        total_questions=exam.total_questions,
        options_count=exam.options_count,
        sheet_mode=getattr(exam, "sheet_mode", "mcq") or "mcq",
        numeric_digits=getattr(exam, "numeric_digits", 6) or 6,
        language=language,
        pages=pages or max(1, (exam.total_questions + (24 if exam.options_count > 5 else 49)) // (25 if exam.options_count > 5 else 50)),
    )
    return Response(
        content=content,
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename=exam_{exam_id}_omr_sheet.pdf"},
    )

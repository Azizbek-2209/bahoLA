from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.analytics.engine import exam_absentees, exam_reports, item_analysis, regional_summary, teacher_summary
from app.auth.dependencies import get_current_user
from app.database import get_db
from app.schemas import AnalyticsSummary


router = APIRouter(prefix="/analytics", tags=["analytics"], dependencies=[Depends(get_current_user)])


@router.get("/teacher", response_model=AnalyticsSummary)
def teacher_dashboard(
    teacher_id: int | None = None,
    school_id: int | None = None,
    class_id: int | None = None,
    db: Session = Depends(get_db),
) -> dict:
    return teacher_summary(db, teacher_id=teacher_id, school_id=school_id, class_id=class_id)


@router.get("/regional")
def regional_dashboard(region_id: int | None = None, subject: str = "Mathematics", db: Session = Depends(get_db)) -> dict:
    return regional_summary(db, region_id=region_id, subject=subject)


@router.get("/exams/{exam_id}/items")
def exam_item_analysis(exam_id: int, db: Session = Depends(get_db)) -> dict:
    return item_analysis(db, exam_id)


@router.get("/exams/{exam_id}/reports")
def exam_report_list(exam_id: int, db: Session = Depends(get_db)) -> dict:
    return exam_reports(db, exam_id)


@router.get("/exams/{exam_id}/absentees")
def exam_absentee_list(exam_id: int, db: Session = Depends(get_db)) -> dict:
    return exam_absentees(db, exam_id)

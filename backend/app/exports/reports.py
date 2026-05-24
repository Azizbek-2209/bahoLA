from io import BytesIO, StringIO

import pandas as pd
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas
from sqlalchemy.orm import Session

from app.models import Exam, Result, Student


def result_rows(db: Session, exam_id: int) -> list[dict]:
    rows = (
        db.query(Result, Student)
        .outerjoin(Student, Result.student_id == Student.id)
        .filter(Result.exam_id == exam_id)
        .order_by(Result.percentage.desc())
        .all()
    )
    return [
        {
            "student_id": result.student_id,
            "student": f"{student.first_name} {student.last_name}" if student else "Unknown",
            "score": result.score,
            "total": result.total,
            "percentage": result.percentage,
            "correct": result.correct_count,
            "wrong": result.wrong_count,
            "skipped": result.skipped_count,
            "created_at": result.created_at.isoformat(),
        }
        for result, student in rows
    ]


def csv_report(db: Session, exam_id: int) -> str:
    rows = result_rows(db, exam_id)
    buffer = StringIO()
    pd.DataFrame(rows).to_csv(buffer, index=False)
    return buffer.getvalue()


def excel_report(db: Session, exam_id: int) -> bytes:
    rows = result_rows(db, exam_id)
    output = BytesIO()
    with pd.ExcelWriter(output, engine="openpyxl") as writer:
        pd.DataFrame(rows).to_excel(writer, sheet_name="Results", index=False)
    output.seek(0)
    return output.read()


def pdf_report(db: Session, exam: Exam) -> bytes:
    rows = result_rows(db, exam.id)
    output = BytesIO()
    pdf = canvas.Canvas(output, pagesize=A4)
    width, height = A4
    pdf.setFillColor(colors.HexColor("#18212f"))
    pdf.rect(0, height - 32 * mm, width, 32 * mm, stroke=0, fill=1)
    pdf.setFillColor(colors.white)
    pdf.setFont("Helvetica-Bold", 16)
    pdf.drawString(18 * mm, height - 15 * mm, exam.title)
    pdf.setFont("Helvetica", 9)
    pdf.drawString(18 * mm, height - 23 * mm, f"{exam.subject} | {exam.topic} | Grade {exam.grade}")

    y = height - 45 * mm
    pdf.setFillColor(colors.HexColor("#222222"))
    pdf.setFont("Helvetica-Bold", 9)
    headers = ["Student", "Score", "%", "Correct", "Wrong", "Skipped"]
    xs = [18, 85, 105, 125, 148, 170]
    for x, header in zip(xs, headers):
        pdf.drawString(x * mm, y, header)
    y -= 7 * mm
    pdf.setFont("Helvetica", 8)
    for row in rows:
        if y < 18 * mm:
            pdf.showPage()
            y = height - 25 * mm
        pdf.drawString(18 * mm, y, str(row["student"])[:34])
        pdf.drawRightString(98 * mm, y, f"{row['score']}/{row['total']}")
        pdf.drawRightString(116 * mm, y, f"{row['percentage']:.1f}")
        pdf.drawRightString(140 * mm, y, str(row["correct"]))
        pdf.drawRightString(160 * mm, y, str(row["wrong"]))
        pdf.drawRightString(188 * mm, y, str(row["skipped"]))
        y -= 6 * mm
    pdf.save()
    output.seek(0)
    return output.read()

from io import BytesIO

import qrcode
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas
from reportlab.platypus import Image


def build_omr_sheet_pdf(
    exam_id: int,
    title: str,
    school_name: str,
    subject: str,
    total_questions: int,
    options_count: int = 4,
    sheet_mode: str = "mcq",
    numeric_digits: int = 6,
    language: str = "en",
    pages: int = 1,
) -> bytes:
    buffer = BytesIO()
    pdf = canvas.Canvas(buffer, pagesize=A4)
    width, height = A4
    labels = _labels(language)
    if options_count > 5 or sheet_mode == "numeric":
        pages = max(pages, (total_questions + 24) // 25)
    questions_per_page = max(1, (total_questions + pages - 1) // pages)
    options = ["True", "False"] if sheet_mode == "true_false" else [chr(ord("A") + index) for index in range(options_count)]

    for page in range(pages):
        start_q = page * questions_per_page + 1
        end_q = min(total_questions, (page + 1) * questions_per_page)
        _draw_header(pdf, width, height, exam_id, title, school_name, subject, page + 1, pages, labels)
        _draw_registration_marks(pdf, width, height)
        _draw_roll_number(pdf, height, labels)
        if sheet_mode == "hybrid":
            _draw_hybrid_grid(pdf, height)
        elif sheet_mode == "numeric":
            _draw_numeric_grid(pdf, height, start_q, end_q, numeric_digits)
        else:
            _draw_answer_grid(pdf, height, start_q, end_q, options, labels["answers"])
        pdf.setFont("Helvetica", 8)
        pdf.setFillColor(colors.HexColor("#555555"))
        pdf.drawString(18 * mm, 12 * mm, labels["instructions"])
        pdf.showPage()

    pdf.save()
    buffer.seek(0)
    return buffer.read()


def _draw_header(
    pdf: canvas.Canvas,
    width: float,
    height: float,
    exam_id: int,
    title: str,
    school_name: str,
    subject: str,
    page: int,
    pages: int,
    labels: dict[str, str],
) -> None:
    pdf.setFillColor(colors.HexColor("#18212f"))
    pdf.rect(0, height - 38 * mm, width, 38 * mm, stroke=0, fill=1)
    pdf.setFillColor(colors.white)
    pdf.setFont("Helvetica-Bold", 18)
    pdf.drawString(18 * mm, height - 17 * mm, title[:48])
    pdf.setFont("Helvetica", 10)
    pdf.drawString(18 * mm, height - 26 * mm, f"{school_name}  |  {subject}  |  {labels['exam_id']} {exam_id}")
    pdf.drawRightString(width - 18 * mm, height - 26 * mm, f"{labels['page']} {page}/{pages}")

    qr = qrcode.make(f"exam:{exam_id}:page:{page}")
    qr_buffer = BytesIO()
    qr.save(qr_buffer, format="PNG")
    qr_buffer.seek(0)
    Image(qr_buffer, width=22 * mm, height=22 * mm).drawOn(pdf, width - 34 * mm, height - 32 * mm)


def _draw_registration_marks(pdf: canvas.Canvas, width: float, height: float) -> None:
    size = 8 * mm
    pad = 1.4 * mm
    marks = [
        (7 * mm, height - 15 * mm),
        (width - 15 * mm, height - 15 * mm),
        (7 * mm, 7 * mm),
        (width - 15 * mm, 7 * mm),
    ]
    for x, y in marks:
        pdf.setFillColor(colors.white)
        pdf.rect(x - pad, y - pad, size + 2 * pad, size + 2 * pad, stroke=0, fill=1)
        pdf.setFillColor(colors.black)
        pdf.rect(x, y, size, size, stroke=0, fill=1)


def _draw_roll_number(pdf: canvas.Canvas, height: float, labels: dict[str, str]) -> None:
    width, _ = A4
    pdf.setStrokeColor(colors.HexColor("#233044"))
    pdf.setFillColor(colors.HexColor("#233044"))
    pdf.setFont("Helvetica-Bold", 10)
    pdf.drawString(_sx(110, width), _sy(225, height), labels["roll_number"])
    pdf.setFont("Helvetica", 7)
    for col in range(6):
        x = _sx(190 + col * 54, width)
        pdf.drawCentredString(x, _sy(240, height), str(col + 1))
        for digit in range(10):
            y = _sy(260 + digit * 27, height)
            pdf.circle(x, y, _sr(11, width), stroke=1, fill=0)
            pdf.drawString(x + _sx(18, width) - _sx(0, width), y - 1.2 * mm, str(digit))


def _draw_answer_grid(pdf: canvas.Canvas, height: float, start_q: int, end_q: int, options: list[str], title: str) -> None:
    width, _ = A4
    pdf.setFillColor(colors.HexColor("#233044"))
    pdf.setFont("Helvetica-Bold", 10)
    pdf.drawString(_sx(110, width), _sy(560, height), title)
    pdf.setFont("Helvetica", 8)
    total = end_q - start_q + 1
    columns = 1 if len(options) > 5 else (2 if total > 30 else 1)
    per_column = (total + columns - 1) // columns
    for q in range(start_q, end_q + 1):
        offset = q - start_q
        col = offset // per_column
        row = offset % per_column
        row_gap = 42 if per_column <= 1 else min(42, max(24, int((1480 - 600) / max(per_column - 1, 1))))
        x_base = 110 + col * 520
        y_center = 600 + row * row_gap
        y = _sy(y_center, height)
        pdf.drawRightString(_sx(x_base + 90, width), y - 1.5 * mm, str(q))
        for idx, option in enumerate(options):
            bx = _sx(x_base + 140 + idx * 62, width)
            pdf.circle(bx, y, _sr(16, width), stroke=1, fill=0)
            pdf.drawCentredString(bx, y - 1.1 * mm, option)


def _draw_hybrid_grid(pdf: canvas.Canvas, height: float) -> None:
    width, _ = A4
    pdf.setFillColor(colors.HexColor("#233044"))
    pdf.setFont("Helvetica-Bold", 11)
    pdf.drawString(_sx(110, width), _sy(540, height), "MCQ ANSWERS 1-15")
    pdf.drawString(_sx(700, width), _sy(540, height), "TRUE / FALSE 16-20")
    pdf.setFont("Helvetica-Bold", 8)
    for idx, option in enumerate(["A", "B", "C", "D", "E"]):
        pdf.drawCentredString(_sx(250 + idx * 62, width), _sy(570, height), option)
    for idx, option in enumerate(["T", "F"]):
        pdf.drawCentredString(_sx(840 + idx * 62, width), _sy(570, height), option)

    pdf.setFont("Helvetica", 8)
    for q in range(1, 16):
        y = _sy(600 + (q - 1) * 42, height)
        pdf.drawRightString(_sx(200, width), y - 1.5 * mm, str(q))
        for idx in range(5):
            bx = _sx(250 + idx * 62, width)
            pdf.circle(bx, y, _sr(16, width), stroke=1, fill=0)

    for q in range(16, 21):
        y = _sy(600 + (q - 16) * 58, height)
        pdf.drawRightString(_sx(790, width), y - 1.5 * mm, str(q))
        for idx, option in enumerate(["T", "F"]):
            bx = _sx(840 + idx * 62, width)
            pdf.circle(bx, y, _sr(16, width), stroke=1, fill=0)
            pdf.drawCentredString(bx, y - 1.1 * mm, option)


def _draw_numeric_grid(pdf: canvas.Canvas, height: float, start_q: int, end_q: int, numeric_digits: int) -> None:
    width, _ = A4
    pdf.setFillColor(colors.HexColor("#233044"))
    pdf.setFont("Helvetica-Bold", 10)
    pdf.drawString(_sx(110, width), _sy(560, height), "NUMERIC ANSWERS")
    pdf.setFont("Helvetica", 7)
    row_top = 605
    row_gap = 330
    digit_gap = 54
    question_gap = 340
    for q in range(start_q, end_q + 1):
        offset = q - start_q
        col = offset % 3
        row = offset // 3
        x_base = 90 + col * question_gap
        y_base = row_top + row * row_gap
        if y_base + 290 > 1500:
            continue
        pdf.setFont("Helvetica-Bold", 8)
        pdf.drawString(_sx(x_base, width), _sy(y_base - 22, height), f"Q{q}")
        pdf.setFont("Helvetica", 7)
        for digit_index in range(numeric_digits):
            x = _sx(x_base + 42 + digit_index * digit_gap, width)
            pdf.drawCentredString(x, _sy(y_base - 5, height), str(digit_index + 1))
            for value in range(10):
                y = _sy(y_base + value * 27, height)
                pdf.circle(x, y, _sr(11, width), stroke=1, fill=0)
                pdf.drawString(x + _sx(14, width) - _sx(0, width), y - 1.2 * mm, str(value))


def _sx(x: float, width: float) -> float:
    return x / 1200 * width


def _sy(y: float, height: float) -> float:
    return height - (y / 1600 * height)


def _sr(radius: float, width: float) -> float:
    return radius / 1200 * width


def _labels(language: str) -> dict[str, str]:
    values = {
        "en": {
            "roll_number": "ROLL NUMBER",
            "answers": "ANSWERS",
            "exam_id": "Exam ID",
            "page": "Page",
            "instructions": "Fill bubbles completely with a dark pen. Do not fold or write near timing marks.",
        },
        "uz": {
            "roll_number": "O'QUVCHI RAQAMI",
            "answers": "JAVOBLAR",
            "exam_id": "Imtihon ID",
            "page": "Sahifa",
            "instructions": "Kataklarni qora ruchka bilan to'liq bo'yang. Belgilar yoniga yozmang.",
        },
        "ru": {
            "roll_number": "НОМЕР УЧЕНИКА",
            "answers": "ОТВЕТЫ",
            "exam_id": "ID экзамена",
            "page": "Страница",
            "instructions": "Полностью закрасьте кружки темной ручкой. Не пишите рядом с метками.",
        },
    }
    return values.get(language, values["en"])

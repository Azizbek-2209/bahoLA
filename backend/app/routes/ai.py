from pathlib import Path
from uuid import uuid4

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from sqlalchemy.orm import Session

from app.ai.providers import generate_mcqs
from app.ai.textbook import detect_chapters, extract_text_from_pdf
from app.auth.dependencies import get_current_user
from app.config import get_settings
from app.database import get_db
from app.models import TextbookUpload, User
from app.schemas import GenerateQuestionsRequest, GeneratedQuestionsResponse


router = APIRouter(prefix="/ai", tags=["ai"], dependencies=[Depends(get_current_user)])


@router.post("/textbooks/upload")
async def upload_textbook(
    subject: str = Form(...),
    grade: int = Form(...),
    teacher_id: int | None = Form(None),
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
) -> dict:
    if not file.filename or not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Upload a PDF textbook")
    storage = get_settings().storage_path / "textbooks"
    storage.mkdir(parents=True, exist_ok=True)
    path = storage / f"{uuid4().hex}_{file.filename}"
    path.write_bytes(await file.read())
    text = extract_text_from_pdf(path)
    chapters = detect_chapters(text)
    upload = TextbookUpload(
        teacher_id=teacher_id,
        file_name=file.filename,
        subject=subject,
        grade=grade,
        chapters=chapters,
        extracted_text_preview=text[:4000],
        status="processed",
    )
    db.add(upload)
    db.commit()
    db.refresh(upload)
    return {"id": upload.id, "chapters": chapters, "preview": text[:600]}


@router.post("/textbooks/{textbook_id}/generate-questions", response_model=GeneratedQuestionsResponse)
async def generate_from_textbook(textbook_id: int, payload: GenerateQuestionsRequest, db: Session = Depends(get_db)) -> GeneratedQuestionsResponse:
    textbook = db.get(TextbookUpload, textbook_id)
    if not textbook:
        raise HTTPException(status_code=404, detail="Textbook not found")
    context = textbook.extracted_text_preview or ""
    request = payload.model_copy(update={"textbook_context": context, "subject": textbook.subject, "grade": textbook.grade})
    provider, questions = await generate_mcqs(request)
    return GeneratedQuestionsResponse(provider=provider, questions=questions)


@router.post("/recommendations")
def recommendations(student_id: int, db: Session = Depends(get_db)) -> dict:
    from app.models import Result

    results = db.query(Result).filter(Result.student_id == student_id).order_by(Result.created_at.desc()).limit(10).all()
    weak_topics: dict[str, int] = {}
    for result in results:
        for topic, stats in (result.topic_analysis or {}).items():
            if stats.get("accuracy", 1) < 0.6:
                weak_topics[topic] = weak_topics.get(topic, 0) + 1
    return {
        "student_id": student_id,
        "weak_topics": weak_topics,
        "recommendations": [
            f"Regenerate similar practice questions for {topic}."
            for topic, count in weak_topics.items()
            if count >= 2
        ],
    }

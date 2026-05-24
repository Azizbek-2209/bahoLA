import re
from pathlib import Path

import fitz


def extract_text_from_pdf(path: Path) -> str:
    document = fitz.open(path)
    parts: list[str] = []
    for page in document:
        parts.append(page.get_text("text"))
    return "\n".join(parts)


def detect_chapters(text: str) -> list[dict]:
    chapter_pattern = re.compile(r"(?im)^\s*(chapter|unit)\s+(\d+|[ivxlcdm]+)\s*[:.-]?\s*(.+)$")
    matches = list(chapter_pattern.finditer(text))
    if not matches:
        return [{"title": "Full Text", "topics": detect_topics(text), "start": 0, "end": len(text)}]
    chapters: list[dict] = []
    for index, match in enumerate(matches):
        start = match.start()
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        chunk = text[start:end]
        chapters.append(
            {
                "title": match.group(3).strip()[:180],
                "number": match.group(2),
                "topics": detect_topics(chunk),
                "start": start,
                "end": end,
            }
        )
    return chapters


def detect_topics(text: str) -> list[str]:
    heading_pattern = re.compile(r"(?m)^\s*(\d+(\.\d+)*\s+)?([A-Z][A-Za-z0-9 ,:/()'-]{4,80})\s*$")
    topics: list[str] = []
    for match in heading_pattern.finditer(text[:60000]):
        topic = match.group(3).strip()
        if len(topic.split()) <= 10 and topic.lower() not in {"questions", "summary", "exercise"}:
            topics.append(topic)
    deduped: list[str] = []
    for topic in topics:
        if topic not in deduped:
            deduped.append(topic)
    return deduped[:30]

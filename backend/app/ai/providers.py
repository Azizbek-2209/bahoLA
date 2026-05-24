import json
from typing import Any

from app.config import get_settings
from app.schemas import GenerateQuestionsRequest, QuestionCreate


SYSTEM_PROMPT = (
    "You are an education assessment designer. Return only strict JSON with a top-level "
    "'questions' array. Each question must include subject, topic, grade, chapter, text, "
    "options, correct_option, difficulty, method, concept, estimated_solve_time_sec."
)


async def generate_mcqs(request: GenerateQuestionsRequest) -> tuple[str, list[QuestionCreate]]:
    settings = get_settings()
    prompt = _build_prompt(request)
    if settings.openai_api_key:
        try:
            questions = await _generate_openai(settings.openai_api_key, settings.openai_model, prompt, request.options_count)
            return "openai", questions
        except Exception as exc:
            print(f"OpenAI generation failed, falling back: {exc.__class__.__name__}")
    if settings.gemini_api_key:
        try:
            questions = await _generate_gemini(settings.gemini_api_key, settings.gemini_model, prompt, request.options_count)
            return "gemini", questions
        except Exception as exc:
            print(f"Gemini generation failed, falling back: {exc.__class__.__name__}")
    return "local-fallback", _fallback_questions(request)


async def _generate_openai(api_key: str, model: str | None, prompt: str, options_count: int) -> list[QuestionCreate]:
    from openai import AsyncOpenAI

    client = AsyncOpenAI(api_key=api_key)
    response = await client.chat.completions.create(
        model=model or "gpt-4.1-mini",
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": prompt},
        ],
        response_format={"type": "json_object"},
        temperature=0.3,
    )
    content = response.choices[0].message.content or "{}"
    return _parse_questions(content, options_count)


async def _generate_gemini(api_key: str, model: str, prompt: str, options_count: int) -> list[QuestionCreate]:
    import google.generativeai as genai

    genai.configure(api_key=api_key)
    gemini = genai.GenerativeModel(model)
    response = await gemini.generate_content_async(f"{SYSTEM_PROMPT}\n\n{prompt}")
    return _parse_questions(response.text or "{}", options_count)


def _build_prompt(request: GenerateQuestionsRequest) -> str:
    context = request.textbook_context or "No textbook context was provided."
    return f"""
Generate {request.count} MCQ questions for:
Subject: {request.subject}
Topic: {request.topic}
Grade: {request.grade}
Chapter: {request.chapter or request.topic}
Difficulty: {request.difficulty}
Answer options per question: {request.options_count}

Use this textbook context if relevant:
{context[:8000]}

Options must be plausible. correct_option must be one of {", ".join(chr(ord("A") + i) for i in range(request.options_count))}.
Classify method, concept, difficulty, and estimated solve time.
"""


def _parse_questions(raw_json: str, options_count: int = 4) -> list[QuestionCreate]:
    data: dict[str, Any] = json.loads(_extract_json(raw_json))
    questions = data.get("questions", [])
    parsed: list[QuestionCreate] = []
    for item in questions:
        options = item.get("options", [])
        if isinstance(options, dict):
            options = [options[key] for key in sorted(options.keys())]
        options = list(options)[:options_count]
        while len(options) < options_count:
            options.append(f"Additional plausible option {len(options) + 1}")
        correct_option = str(item["correct_option"]).upper()[:1]
        if correct_option not in [chr(ord("A") + i) for i in range(options_count)]:
            correct_option = "A"
        parsed.append(
            QuestionCreate(
                subject=item["subject"],
                topic=item["topic"],
                grade=int(item["grade"]),
                chapter=item.get("chapter"),
                text=item["text"],
                options=options,
                correct_option=correct_option,
                difficulty=item.get("difficulty", "medium"),
                method=item.get("method"),
                concept=item.get("concept"),
                estimated_solve_time_sec=int(item.get("estimated_solve_time_sec", 60)),
            )
        )
    return parsed


def _extract_json(text: str) -> str:
    text = text.strip()
    if text.startswith("```"):
        text = text.strip("`")
        if text.startswith("json"):
            text = text[4:]
    start = text.find("{")
    end = text.rfind("}")
    if start >= 0 and end >= 0:
        return text[start : end + 1]
    return text


def _fallback_questions(request: GenerateQuestionsRequest) -> list[QuestionCreate]:
    difficulties = ["easy", "medium", "hard"] if request.difficulty == "mixed" else [request.difficulty]
    questions: list[QuestionCreate] = []
    for index in range(request.count):
        difficulty = difficulties[index % len(difficulties)]
        labels = [chr(ord("A") + i) for i in range(request.options_count)]
        correct = labels[index % len(labels)]
        options = [
            f"{request.topic} key idea {index + 1}",
            f"Related distractor {index + 1}",
            f"Common misconception {index + 1}",
            f"Advanced application {index + 1}",
        ]
        while len(options) < request.options_count:
            options.append(f"Extended distractor {len(options) + 1} for {request.topic}")
        questions.append(
            QuestionCreate(
                subject=request.subject,
                topic=request.topic,
                grade=request.grade,
                chapter=request.chapter or request.topic,
                text=f"Which statement best matches {request.topic} concept {index + 1}?",
                options=options,
                correct_option=correct,
                difficulty=difficulty,
                method="concept recall" if difficulty == "easy" else "application and elimination",
                concept=f"{request.topic} concept {index + 1}",
                estimated_solve_time_sec=45 + (index % 4) * 15,
            )
        )
    return questions

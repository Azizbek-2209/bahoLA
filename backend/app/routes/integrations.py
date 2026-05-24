from fastapi import APIRouter, Depends

from app.auth.dependencies import get_current_user


router = APIRouter(prefix="/integrations", tags=["integrations"], dependencies=[Depends(get_current_user)])


@router.get("/catalog")
def catalog() -> dict:
    return {
        "connectors": [
            {"id": "csv", "name": "CSV/SIS Import", "status": "available", "direction": "import/export"},
            {"id": "webhook", "name": "Webhook", "status": "available", "direction": "outbound"},
            {"id": "hemis", "name": "HEMIS", "status": "demo_ready", "direction": "score publish"},
            {"id": "kundalik", "name": "Kundalik.com", "status": "demo_ready", "direction": "score publish"},
            {"id": "google-classroom", "name": "Google Classroom", "status": "demo_ready", "direction": "sync"},
            {"id": "moodle", "name": "Moodle", "status": "demo_ready", "direction": "sync"},
            {"id": "zapier", "name": "Zapier", "status": "demo_ready", "direction": "automation"},
        ]
    }


@router.post("/webhook/test")
def test_webhook(payload: dict) -> dict:
    return {"status": "queued", "target": payload.get("url"), "event": payload.get("event", "exam.result.published")}


@router.post("/publish")
def publish_results(payload: dict) -> dict:
    platform = payload.get("platform", "webhook")
    if platform == "csv":
        return {
            "status": "ready",
            "platform": platform,
            "message": "CSV and Excel exports are ready from the exam reporting screen.",
        }
    messages = {
        "hemis": "Demo HEMIS upload queued. Add official credentials for production sync.",
        "kundalik": "Demo Kundalik.com gradebook push queued. Add official credentials for production sync.",
        "google-classroom": "Google Classroom classwork draft prepared.",
        "moodle": "Moodle grade export package prepared.",
        "zapier": "Zapier automation event queued.",
        "webhook": "Webhook test event queued.",
    }
    return {
        "status": "queued",
        "platform": platform,
        "exam_id": payload.get("exam_id"),
        "message": messages.get(platform, f"{platform} action queued."),
    }

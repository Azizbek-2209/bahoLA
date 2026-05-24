from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text

from app.config import get_settings
from app.database import Base, SessionLocal, engine
from app.routes import ai, analytics, auth, exams, exports, integrations, omr, public, schools, sync
from app.seed import seed_demo_data


settings = get_settings()
app = FastAPI(title=settings.app_name, version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origin_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def startup() -> None:
    Base.metadata.create_all(bind=engine)
    _ensure_sqlite_columns()
    settings.storage_path.mkdir(parents=True, exist_ok=True)
    db = SessionLocal()
    try:
        seed_demo_data(db)
    finally:
        db.close()


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "app": settings.app_name, "environment": settings.environment}


def _ensure_sqlite_columns() -> None:
    if not settings.database_url.startswith("sqlite"):
        return
    with engine.begin() as conn:
        exam_columns = {row[1] for row in conn.execute(text("PRAGMA table_info(exams)"))}
        if "sheet_mode" not in exam_columns:
            conn.execute(text("ALTER TABLE exams ADD COLUMN sheet_mode VARCHAR(32) DEFAULT 'mcq'"))
        if "numeric_digits" not in exam_columns:
            conn.execute(text("ALTER TABLE exams ADD COLUMN numeric_digits INTEGER DEFAULT 6"))
        scan_columns = {row[1] for row in conn.execute(text("PRAGMA table_info(scanned_papers)"))}
        if "device_id" not in scan_columns:
            conn.execute(text("ALTER TABLE scanned_papers ADD COLUMN device_id VARCHAR(120)"))


app.include_router(auth.router)
app.include_router(schools.router)
app.include_router(exams.router)
app.include_router(omr.router)
app.include_router(ai.router)
app.include_router(analytics.router)
app.include_router(exports.router)
app.include_router(sync.router)
app.include_router(integrations.router)
app.include_router(public.router)

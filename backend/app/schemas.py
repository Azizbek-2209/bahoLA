from datetime import datetime
from typing import Any

from pydantic import BaseModel, EmailStr, Field


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: "UserRead"


class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6)
    full_name: str
    role: str = "teacher"
    school_id: int | None = None


class UserRead(BaseModel):
    id: int
    email: EmailStr
    full_name: str
    role: str
    school_id: int | None = None

    model_config = {"from_attributes": True}


class RegionCreate(BaseModel):
    name: str
    code: str | None = None


class DistrictCreate(BaseModel):
    name: str
    region_id: int
    code: str | None = None


class SchoolCreate(BaseModel):
    name: str
    district_id: int
    code: str | None = None
    logo_url: str | None = None


class ClassCreate(BaseModel):
    school_id: int
    grade: int
    name: str
    teacher_id: int | None = None
    academic_year: str = "2026"


class StudentCreate(BaseModel):
    school_id: int
    class_id: int
    section_id: int | None = None
    roll_number: str
    first_name: str
    last_name: str
    guardian_phone: str | None = None


class StudentRead(BaseModel):
    id: int
    roll_number: str
    first_name: str
    last_name: str
    guardian_phone: str | None = None
    class_id: int


class StudentsImportRequest(BaseModel):
    students: list[StudentCreate] = Field(default_factory=list)


class ClassRead(BaseModel):
    id: int
    school_id: int
    grade: int
    name: str
    academic_year: str
    student_count: int = 0


class QuestionCreate(BaseModel):
    subject: str
    topic: str
    grade: int
    chapter: str | None = None
    text: str
    options: list[str]
    correct_option: str
    difficulty: str = "medium"
    method: str | None = None
    concept: str | None = None
    estimated_solve_time_sec: int = 60


class QuestionRead(QuestionCreate):
    id: int

    model_config = {"from_attributes": True}


class ExamCreate(BaseModel):
    school_id: int
    teacher_id: int | None = None
    class_id: int | None = None
    title: str
    subject: str
    topic: str
    grade: int
    difficulty: str = "mixed"
    total_questions: int = Field(default=20, ge=1, le=200)
    options_count: int = Field(default=5, ge=2, le=5)
    sheet_mode: str = "mcq"
    numeric_digits: int = Field(default=6, ge=1, le=9)
    duration_minutes: int = Field(default=45, ge=1)
    questions: list[QuestionCreate] = Field(default_factory=list)


class ExamRead(BaseModel):
    id: int
    title: str
    subject: str
    topic: str
    grade: int
    difficulty: str
    total_questions: int
    options_count: int
    sheet_mode: str = "mcq"
    numeric_digits: int = 6
    duration_minutes: int
    status: str
    questions: list[QuestionRead] = Field(default_factory=list)
    answer_key: dict[str, str] = Field(default_factory=dict)

    model_config = {"from_attributes": True}


class GenerateQuestionsRequest(BaseModel):
    subject: str
    topic: str
    grade: int
    chapter: str | None = None
    count: int = Field(default=10, ge=1, le=100)
    options_count: int = Field(default=5, ge=2, le=5)
    difficulty: str = "mixed"
    textbook_context: str | None = None


class GeneratedQuestionsResponse(BaseModel):
    provider: str
    questions: list[QuestionCreate]


class ScanResponse(BaseModel):
    result_id: int
    scanned_paper_id: int
    roll_number: str | None
    score: float
    total: int
    percentage: float
    correct_answers: int
    wrong_answers: int
    skipped_answers: int
    answers: dict[str, Any]
    topic_analysis: dict[str, Any]
    solving_time_analysis: dict[str, Any]
    confidence: float
    ai_recommendations: list[str]


class ManualCheckRequest(BaseModel):
    exam_id: int
    student_id: int | None = None
    roll_number: str | None = None
    detected_answers: dict[str, str | None]
    confidence: float = 1
    device_id: str | None = None


class ExamSettingsUpdate(BaseModel):
    title: str | None = None
    duration_minutes: int | None = Field(default=None, ge=1)
    difficulty: str | None = None
    status: str | None = None


class OfflineScanPayload(BaseModel):
    offline_scan_id: str
    exam_id: int
    student_id: int | None = None
    roll_number: str | None = None
    detected_answers: dict[str, str | None]
    confidence: float = 1
    device_id: str | None = None
    created_at: datetime | None = None


class AnalyticsSummary(BaseModel):
    average_score: float
    scan_count: int
    weak_students: list[dict[str, Any]]
    struggling_students: list[dict[str, Any]] = Field(default_factory=list)
    student_rankings: list[dict[str, Any]] = Field(default_factory=list)
    weak_topics: list[dict[str, Any]]
    hardest_questions: list[dict[str, Any]]
    slowest_questions: list[dict[str, Any]]
    ai_alerts: list[str]


Token.model_rebuild()

from datetime import datetime

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, JSON, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.session import Base


class TimestampMixin:
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)


class Region(Base, TimestampMixin):
    __tablename__ = "regions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(180), unique=True, nullable=False)
    code: Mapped[str | None] = mapped_column(String(32), unique=True)

    districts: Mapped[list["District"]] = relationship(back_populates="region", cascade="all, delete-orphan")


class District(Base, TimestampMixin):
    __tablename__ = "districts"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(180), nullable=False)
    code: Mapped[str | None] = mapped_column(String(32))
    region_id: Mapped[int] = mapped_column(ForeignKey("regions.id"), nullable=False)

    region: Mapped[Region] = relationship(back_populates="districts")
    schools: Mapped[list["School"]] = relationship(back_populates="district", cascade="all, delete-orphan")


class School(Base, TimestampMixin):
    __tablename__ = "schools"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(220), nullable=False)
    code: Mapped[str | None] = mapped_column(String(64), unique=True)
    logo_url: Mapped[str | None] = mapped_column(String(500))
    district_id: Mapped[int] = mapped_column(ForeignKey("districts.id"), nullable=False)

    district: Mapped[District] = relationship(back_populates="schools")
    classes: Mapped[list["ClassGroup"]] = relationship(back_populates="school", cascade="all, delete-orphan")
    students: Mapped[list["Student"]] = relationship(back_populates="school", cascade="all, delete-orphan")
    teachers: Mapped[list["Teacher"]] = relationship(back_populates="school", cascade="all, delete-orphan")


class User(Base, TimestampMixin):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True, nullable=False)
    full_name: Mapped[str] = mapped_column(String(220), nullable=False)
    hashed_password: Mapped[str] = mapped_column(String(255), nullable=False)
    role: Mapped[str] = mapped_column(String(32), nullable=False, default="teacher")
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    school_id: Mapped[int | None] = mapped_column(ForeignKey("schools.id"))


class Teacher(Base, TimestampMixin):
    __tablename__ = "teachers"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    school_id: Mapped[int] = mapped_column(ForeignKey("schools.id"), nullable=False)
    employee_code: Mapped[str | None] = mapped_column(String(64), unique=True)
    subject: Mapped[str | None] = mapped_column(String(120))

    school: Mapped[School] = relationship(back_populates="teachers")
    user: Mapped[User | None] = relationship()


class ClassGroup(Base, TimestampMixin):
    __tablename__ = "classes"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    school_id: Mapped[int] = mapped_column(ForeignKey("schools.id"), nullable=False)
    teacher_id: Mapped[int | None] = mapped_column(ForeignKey("teachers.id"))
    grade: Mapped[int] = mapped_column(Integer, nullable=False)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    academic_year: Mapped[str] = mapped_column(String(32), default="2026")

    school: Mapped[School] = relationship(back_populates="classes")
    teacher: Mapped[Teacher | None] = relationship()
    sections: Mapped[list["Section"]] = relationship(back_populates="class_group", cascade="all, delete-orphan")
    students: Mapped[list["Student"]] = relationship(back_populates="class_group")


class Section(Base, TimestampMixin):
    __tablename__ = "sections"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    class_id: Mapped[int] = mapped_column(ForeignKey("classes.id"), nullable=False)
    name: Mapped[str] = mapped_column(String(32), nullable=False)

    class_group: Mapped[ClassGroup] = relationship(back_populates="sections")


class Student(Base, TimestampMixin):
    __tablename__ = "students"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    school_id: Mapped[int] = mapped_column(ForeignKey("schools.id"), nullable=False)
    class_id: Mapped[int] = mapped_column(ForeignKey("classes.id"), nullable=False)
    section_id: Mapped[int | None] = mapped_column(ForeignKey("sections.id"))
    roll_number: Mapped[str] = mapped_column(String(32), index=True, nullable=False)
    first_name: Mapped[str] = mapped_column(String(120), nullable=False)
    last_name: Mapped[str] = mapped_column(String(120), nullable=False)
    guardian_phone: Mapped[str | None] = mapped_column(String(64))

    user: Mapped[User | None] = relationship()
    school: Mapped[School] = relationship(back_populates="students")
    class_group: Mapped[ClassGroup] = relationship(back_populates="students")
    section: Mapped[Section | None] = relationship()


class Exam(Base, TimestampMixin):
    __tablename__ = "exams"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    school_id: Mapped[int] = mapped_column(ForeignKey("schools.id"), nullable=False)
    teacher_id: Mapped[int | None] = mapped_column(ForeignKey("teachers.id"))
    class_id: Mapped[int | None] = mapped_column(ForeignKey("classes.id"))
    title: Mapped[str] = mapped_column(String(220), nullable=False)
    subject: Mapped[str] = mapped_column(String(120), nullable=False)
    topic: Mapped[str] = mapped_column(String(180), nullable=False)
    grade: Mapped[int] = mapped_column(Integer, nullable=False)
    difficulty: Mapped[str] = mapped_column(String(32), default="mixed")
    total_questions: Mapped[int] = mapped_column(Integer, default=20)
    options_count: Mapped[int] = mapped_column(Integer, default=4)
    sheet_mode: Mapped[str] = mapped_column(String(32), default="mcq")
    numeric_digits: Mapped[int] = mapped_column(Integer, default=6)
    duration_minutes: Mapped[int] = mapped_column(Integer, default=45)
    status: Mapped[str] = mapped_column(String(32), default="draft")

    questions: Mapped[list["Question"]] = relationship(back_populates="exam", cascade="all, delete-orphan")
    answer_key: Mapped["AnswerKey | None"] = relationship(back_populates="exam", cascade="all, delete-orphan", uselist=False)


class Question(Base, TimestampMixin):
    __tablename__ = "questions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    exam_id: Mapped[int | None] = mapped_column(ForeignKey("exams.id"))
    subject: Mapped[str] = mapped_column(String(120), nullable=False)
    topic: Mapped[str] = mapped_column(String(180), nullable=False)
    grade: Mapped[int] = mapped_column(Integer, nullable=False)
    chapter: Mapped[str | None] = mapped_column(String(220))
    text: Mapped[str] = mapped_column(Text, nullable=False)
    options: Mapped[list[str]] = mapped_column(JSON, nullable=False)
    correct_option: Mapped[str] = mapped_column(String(8), nullable=False)
    difficulty: Mapped[str] = mapped_column(String(32), default="medium")
    method: Mapped[str | None] = mapped_column(String(180))
    concept: Mapped[str | None] = mapped_column(String(180))
    estimated_solve_time_sec: Mapped[int] = mapped_column(Integer, default=60)

    exam: Mapped[Exam | None] = relationship(back_populates="questions")


class AnswerKey(Base, TimestampMixin):
    __tablename__ = "answer_keys"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    exam_id: Mapped[int] = mapped_column(ForeignKey("exams.id"), unique=True, nullable=False)
    key: Mapped[dict[str, str]] = mapped_column(JSON, nullable=False)

    exam: Mapped[Exam] = relationship(back_populates="answer_key")


class ScannedPaper(Base, TimestampMixin):
    __tablename__ = "scanned_papers"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    exam_id: Mapped[int] = mapped_column(ForeignKey("exams.id"), nullable=False)
    student_id: Mapped[int | None] = mapped_column(ForeignKey("students.id"))
    image_path: Mapped[str | None] = mapped_column(String(600))
    confidence: Mapped[float] = mapped_column(Float, default=0)
    roll_number: Mapped[str | None] = mapped_column(String(32))
    detected_answers: Mapped[dict] = mapped_column(JSON, default=dict)
    raw_marks: Mapped[dict] = mapped_column(JSON, default=dict)
    offline_scan_id: Mapped[str | None] = mapped_column(String(120), unique=True)
    device_id: Mapped[str | None] = mapped_column(String(120))
    synced: Mapped[bool] = mapped_column(Boolean, default=True)


class Result(Base, TimestampMixin):
    __tablename__ = "results"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    exam_id: Mapped[int] = mapped_column(ForeignKey("exams.id"), nullable=False)
    student_id: Mapped[int | None] = mapped_column(ForeignKey("students.id"))
    scanned_paper_id: Mapped[int | None] = mapped_column(ForeignKey("scanned_papers.id"))
    score: Mapped[float] = mapped_column(Float, default=0)
    total: Mapped[int] = mapped_column(Integer, default=0)
    percentage: Mapped[float] = mapped_column(Float, default=0)
    correct_count: Mapped[int] = mapped_column(Integer, default=0)
    wrong_count: Mapped[int] = mapped_column(Integer, default=0)
    skipped_count: Mapped[int] = mapped_column(Integer, default=0)
    answers: Mapped[dict] = mapped_column(JSON, default=dict)
    topic_analysis: Mapped[dict] = mapped_column(JSON, default=dict)
    solving_time_analysis: Mapped[dict] = mapped_column(JSON, default=dict)


class AnalyticsEvent(Base, TimestampMixin):
    __tablename__ = "analytics"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    scope: Mapped[str] = mapped_column(String(32), nullable=False)
    scope_id: Mapped[int] = mapped_column(Integer, nullable=False)
    metric: Mapped[str] = mapped_column(String(120), nullable=False)
    payload: Mapped[dict] = mapped_column(JSON, default=dict)


class TextbookUpload(Base, TimestampMixin):
    __tablename__ = "textbook_uploads"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    teacher_id: Mapped[int | None] = mapped_column(ForeignKey("teachers.id"))
    file_name: Mapped[str] = mapped_column(String(320), nullable=False)
    subject: Mapped[str] = mapped_column(String(120), nullable=False)
    grade: Mapped[int] = mapped_column(Integer, nullable=False)
    chapters: Mapped[list[dict]] = mapped_column(JSON, default=list)
    extracted_text_preview: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(32), default="processed")

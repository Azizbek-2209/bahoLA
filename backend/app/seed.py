from sqlalchemy.orm import Session

from app.auth.security import get_password_hash
from app.models import AnswerKey, ClassGroup, District, Exam, Question, Region, School, Section, Student, Teacher, User


def seed_demo_data(db: Session) -> None:
    if db.query(User).first():
        return

    region = Region(name="Demo Region", code="DR")
    district = District(name="Central District", code="CD", region=region)
    school = School(name="bahoLA Demo School", code="BLA001", district=district)
    db.add_all([region, district, school])
    db.flush()

    teacher_user = User(
        email="teacher@example.com",
        full_name="Demo Teacher",
        hashed_password=get_password_hash("password123"),
        role="teacher",
        school_id=school.id,
    )
    admin_user = User(
        email="admin@example.com",
        full_name="School Admin",
        hashed_password=get_password_hash("password123"),
        role="school_admin",
        school_id=school.id,
    )
    regional_user = User(
        email="regional@example.com",
        full_name="Regional Admin",
        hashed_password=get_password_hash("password123"),
        role="regional_admin",
    )
    db.add_all([teacher_user, admin_user, regional_user])
    db.flush()

    teacher = Teacher(user_id=teacher_user.id, school_id=school.id, employee_code="T001", subject="Mathematics")
    db.add(teacher)
    db.flush()
    class_group = None
    for grade in range(1, 12):
        for color in ("Blue", "Green"):
            item = ClassGroup(
                school_id=school.id,
                teacher_id=teacher.id,
                grade=grade,
                name=f"{grade} {color}",
                academic_year="2026",
            )
            db.add(item)
            db.flush()
            db.add(Section(class_id=item.id, name=color))
            if grade == 8 and color == "Blue":
                class_group = item
    db.flush()
    section = db.query(Section).filter(Section.class_id == class_group.id).first()
    students = [
        Student(school_id=school.id, class_id=class_group.id, section_id=section.id, roll_number=f"10000{i}", first_name=name, last_name="Student")
        for i, name in enumerate(["Ali", "Maya", "Sara", "Omar"], start=1)
    ]
    db.add_all(students)

    exam = Exam(
        school_id=school.id,
        teacher_id=teacher.id,
        class_id=class_group.id,
        title="Algebra Diagnostic",
        subject="Mathematics",
        topic="Linear Equations",
        grade=8,
        difficulty="mixed",
        total_questions=20,
        options_count=4,
        duration_minutes=40,
        status="ready",
    )
    db.add(exam)
    db.flush()
    answer_key = {}
    for index in range(1, 21):
        correct = ["A", "B", "C", "D"][(index - 1) % 4]
        answer_key[str(index)] = correct
        db.add(
            Question(
                exam_id=exam.id,
                subject="Mathematics",
                topic="Linear Equations" if index <= 10 else "Word Problems",
                grade=8,
                chapter="Algebra",
                text=f"Solve linear equation practice item {index}.",
                options=["Option A", "Option B", "Option C", "Option D"],
                correct_option=correct,
                difficulty=["easy", "medium", "hard"][index % 3],
                method="balancing equations",
                concept="variables and constants",
                estimated_solve_time_sec=45 + (index % 4) * 15,
            )
        )
    db.add(AnswerKey(exam_id=exam.id, key=answer_key))
    db.commit()

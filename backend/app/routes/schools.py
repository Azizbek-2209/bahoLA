from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.auth.dependencies import get_current_user
from app.database import get_db
from app.models import ClassGroup, District, Region, School, Section, Student, User
from app.schemas import ClassCreate, DistrictCreate, RegionCreate, SchoolCreate, StudentCreate, StudentsImportRequest


router = APIRouter(prefix="/schools", tags=["schools"], dependencies=[Depends(get_current_user)])

CLASS_COLORS = ("Blue", "Green")


def _canonical_class_names() -> list[tuple[int, str]]:
    return [(grade, f"{grade} {color}") for grade in range(1, 12) for color in CLASS_COLORS]


def _ensure_canonical_classes(db: Session) -> None:
    school = db.query(School).order_by(School.id).first()
    if not school:
        return
    existing = {
        (item.grade, item.name): item
        for item in db.query(ClassGroup).filter(ClassGroup.school_id == school.id).all()
    }
    changed = False
    for grade, name in _canonical_class_names():
        class_group = existing.get((grade, name))
        if class_group is None:
            class_group = ClassGroup(
                school_id=school.id,
                grade=grade,
                name=name,
                academic_year="2026",
            )
            db.add(class_group)
            db.flush()
            changed = True
        if not db.query(Section).filter(Section.class_id == class_group.id).first():
            db.add(Section(class_id=class_group.id, name=name.split()[-1]))
            changed = True
    if changed:
        db.commit()


def _is_canonical_class(item: ClassGroup) -> bool:
    return (item.grade, item.name) in set(_canonical_class_names())


def _class_sort_key(item: ClassGroup) -> tuple[int, int]:
    return (item.grade, 0 if item.name.endswith("Blue") else 1)


@router.get("/structure")
def structure(db: Session = Depends(get_db)) -> dict:
    _ensure_canonical_classes(db)
    regions = db.query(Region).all()
    return {
        "regions": [
            {
                "id": region.id,
                "name": region.name,
                "districts": [
                    {
                        "id": district.id,
                        "name": district.name,
                        "schools": [
                            {
                                "id": school.id,
                                "name": school.name,
                                "classes": [
                                    {"id": item.id, "grade": item.grade, "name": item.name}
                                    for item in school.classes
                                    if _is_canonical_class(item)
                                ],
                            }
                            for school in district.schools
                        ],
                    }
                    for district in region.districts
                ],
            }
            for region in regions
        ]
    }


@router.post("/regions")
def create_region(payload: RegionCreate, db: Session = Depends(get_db)) -> dict:
    region = Region(name=payload.name, code=payload.code)
    db.add(region)
    db.commit()
    db.refresh(region)
    return {"id": region.id, "name": region.name}


@router.post("/districts")
def create_district(payload: DistrictCreate, db: Session = Depends(get_db)) -> dict:
    district = District(name=payload.name, code=payload.code, region_id=payload.region_id)
    db.add(district)
    db.commit()
    db.refresh(district)
    return {"id": district.id, "name": district.name}


@router.post("")
def create_school(payload: SchoolCreate, db: Session = Depends(get_db)) -> dict:
    school = School(name=payload.name, code=payload.code, logo_url=payload.logo_url, district_id=payload.district_id)
    db.add(school)
    db.commit()
    db.refresh(school)
    return {"id": school.id, "name": school.name}


@router.post("/classes")
def create_class(payload: ClassCreate, db: Session = Depends(get_db)) -> dict:
    _ensure_canonical_classes(db)
    color = "Green" if "green" in payload.name.lower() else "Blue"
    grade = min(11, max(1, payload.grade))
    name = f"{grade} {color}"
    class_group = (
        db.query(ClassGroup)
        .filter(ClassGroup.grade == grade, ClassGroup.name == name)
        .first()
    )
    if class_group is None:
        class_group = ClassGroup(
            school_id=payload.school_id,
            teacher_id=payload.teacher_id,
            grade=grade,
            name=name,
            academic_year=payload.academic_year,
        )
        db.add(class_group)
        db.flush()
    section = db.query(Section).filter(Section.class_id == class_group.id).first()
    if section is None:
        section = Section(class_id=class_group.id, name=color)
        db.add(section)
        db.commit()
        db.refresh(class_group)
    else:
        db.commit()
    return {"id": class_group.id, "name": class_group.name, "section_id": section.id}


@router.get("/classes")
def list_classes(db: Session = Depends(get_db)) -> list[dict]:
    _ensure_canonical_classes(db)
    classes = [
        item
        for item in db.query(ClassGroup).order_by(ClassGroup.grade, ClassGroup.name).all()
        if _is_canonical_class(item)
    ]
    classes.sort(key=_class_sort_key)
    return [
        {
            "id": item.id,
            "school_id": item.school_id,
            "grade": item.grade,
            "name": item.name,
            "academic_year": item.academic_year,
            "student_count": len(item.students),
        }
        for item in classes
    ]


@router.get("/classes/{class_id}/students")
def class_students(class_id: int, db: Session = Depends(get_db)) -> list[dict]:
    return [
        {
            "id": student.id,
            "roll_number": student.roll_number,
            "name": f"{student.first_name} {student.last_name}",
            "class_id": student.class_id,
        }
        for student in db.query(Student).filter(Student.class_id == class_id).order_by(Student.roll_number).all()
    ]


@router.post("/students")
def create_student(payload: StudentCreate, db: Session = Depends(get_db)) -> dict:
    student = Student(**payload.model_dump())
    db.add(student)
    db.commit()
    db.refresh(student)
    return {"id": student.id, "roll_number": student.roll_number, "name": f"{student.first_name} {student.last_name}"}


@router.post("/students/import")
def import_students(payload: StudentsImportRequest, db: Session = Depends(get_db)) -> dict:
    imported: list[dict] = []
    skipped: list[dict] = []
    for item in payload.students:
        existing = (
            db.query(Student)
            .filter(Student.class_id == item.class_id, Student.roll_number == item.roll_number)
            .first()
        )
        if existing:
            skipped.append({"roll_number": item.roll_number, "reason": "duplicate roll number"})
            continue
        student = Student(**item.model_dump())
        db.add(student)
        db.flush()
        imported.append(
            {
                "id": student.id,
                "roll_number": student.roll_number,
                "name": f"{student.first_name} {student.last_name}",
            }
        )
    db.commit()
    return {"imported": imported, "skipped": skipped, "imported_count": len(imported), "skipped_count": len(skipped)}


@router.post("/classes/{class_id}/demo-roster")
def add_demo_roster(class_id: int, db: Session = Depends(get_db)) -> dict:
    class_group = db.get(ClassGroup, class_id)
    if not class_group:
        return {"imported": [], "skipped": [{"reason": "class not found"}], "imported_count": 0, "skipped_count": 1}

    names = [
        ("100001", "Saud", "Abdulwahed"),
        ("100002", "Hermione", "Granger"),
        ("100003", "Peter", "Parker"),
        ("100004", "Elle", "Woods"),
        ("100005", "Troy", "Bolton"),
        ("100006", "Gabriella", "Montez"),
        ("100007", "Cady", "Heron"),
        ("100008", "Ferris", "Bueller"),
        ("100009", "Cher", "Horowitz"),
        ("100010", "Wednesday", "Addams"),
    ]
    imported: list[dict] = []
    skipped: list[dict] = []
    for roll, first_name, last_name in names:
        existing = (
            db.query(Student)
            .filter(Student.class_id == class_id, Student.roll_number == roll)
            .first()
        )
        if existing:
            skipped.append({"roll_number": roll, "reason": "duplicate roll number"})
            continue
        student = Student(
            school_id=class_group.school_id,
            class_id=class_id,
            roll_number=roll,
            first_name=first_name,
            last_name=last_name,
        )
        db.add(student)
        db.flush()
        imported.append({"id": student.id, "roll_number": roll, "name": f"{first_name} {last_name}"})
    db.commit()
    return {"imported": imported, "skipped": skipped, "imported_count": len(imported), "skipped_count": len(skipped)}

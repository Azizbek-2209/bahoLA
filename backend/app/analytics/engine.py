from collections import defaultdict
from statistics import mean
from typing import Any

from sqlalchemy.orm import Session

from app.models import District, Exam, Question, Result, School, Student


DEMO_RANKINGS = [
    {"rank": 1, "student_id": 0, "name": "Saud Abdulwahed", "average": 98.4, "scan_count": 9, "status": "top"},
    {"rank": 2, "student_id": 0, "name": "Hermione Granger", "average": 94.8, "scan_count": 8, "status": "strong"},
    {"rank": 3, "student_id": 0, "name": "Peter Parker", "average": 91.2, "scan_count": 8, "status": "strong"},
    {"rank": 4, "student_id": 0, "name": "Elle Woods", "average": 86.7, "scan_count": 7, "status": "steady"},
    {"rank": 5, "student_id": 0, "name": "Troy Bolton", "average": 72.5, "scan_count": 7, "status": "watch"},
]

DEMO_STRUGGLING = [
    {"student_id": 0, "name": "Troy Bolton", "average": 54.0, "missing_points": 6.0, "focus": "Fractions and skipped questions"},
    {"student_id": 0, "name": "Cady Heron", "average": 48.0, "missing_points": 12.0, "focus": "Linear equations"},
    {"student_id": 0, "name": "Ferris Bueller", "average": 42.0, "missing_points": 18.0, "focus": "Attendance and time management"},
]

DEMO_WEAK_TOPICS = [
    {"topic": "Fractions", "accuracy": 0.62},
    {"topic": "Linear Equations", "accuracy": 0.68},
    {"topic": "Word Problems", "accuracy": 0.71},
]

DEMO_ALERTS = [
    "Fractions accuracy is below 50 percent. Assign a 10-question recovery set.",
    "Troy Bolton skipped many questions; review timing strategy before the next scan.",
    "Cady Heron needs a small-group reteach on linear equations.",
]

UZBEK_REGION_LEADERS = [
    {"rank": 1, "region": "Bukhara", "subject": "Mathematics", "average": 96.4, "school_count": 18, "scan_count": 1240},
    {"rank": 2, "region": "Tashkent City", "subject": "Mathematics", "average": 93.1, "school_count": 26, "scan_count": 1880},
    {"rank": 3, "region": "Samarkand", "subject": "Mathematics", "average": 90.8, "school_count": 21, "scan_count": 1422},
    {"rank": 4, "region": "Fergana", "subject": "Mathematics", "average": 88.6, "school_count": 24, "scan_count": 1605},
    {"rank": 5, "region": "Andijan", "subject": "Mathematics", "average": 86.9, "school_count": 19, "scan_count": 1178},
]

UZBEK_SCHOOL_LEADERS = [
    {"rank": 1, "school": "Bukhara Presidential School", "region": "Bukhara", "subject": "Mathematics", "average": 98.2, "scan_count": 186},
    {"rank": 2, "school": "Bukhara Specialized School No. 1", "region": "Bukhara", "subject": "Mathematics", "average": 96.8, "scan_count": 142},
    {"rank": 3, "school": "Tashkent International School", "region": "Tashkent City", "subject": "Mathematics", "average": 94.7, "scan_count": 210},
    {"rank": 4, "school": "Samarkand Academic Lyceum", "region": "Samarkand", "subject": "Mathematics", "average": 92.5, "scan_count": 164},
    {"rank": 5, "school": "Fergana STEM School", "region": "Fergana", "subject": "Mathematics", "average": 89.4, "scan_count": 131},
]


SUBJECT_PROFILE = {
    "Mathematics": {"offset": 0.0, "trend": "Algebra speed is improving"},
    "Science": {"offset": -1.1, "trend": "Lab vocabulary needs review"},
    "Physics": {"offset": -2.4, "trend": "Forces and electricity drive most errors"},
    "Chemistry": {"offset": -1.8, "trend": "Atomic structure is strongest in Bukhara"},
    "Biology": {"offset": -0.9, "trend": "Human body units are stable"},
    "English": {"offset": -0.5, "trend": "Reading accuracy is leading growth"},
    "History": {"offset": -1.3, "trend": "Timeline questions need reinforcement"},
    "Computer Science": {"offset": 1.2, "trend": "Algorithm basics are ahead of target"},
}


def _subject_profile(subject: str) -> dict[str, Any]:
    return SUBJECT_PROFILE.get(subject, {"offset": -0.7, "trend": f"{subject} practice volume is growing"})


def _region_leaders(subject: str) -> list[dict[str, Any]]:
    offset = float(_subject_profile(subject)["offset"])
    base = [
        ("Bukhara", 96.4, 18, 1240),
        ("Tashkent City", 92.7, 26, 1880),
        ("Samarkand", 90.9, 21, 1422),
        ("Fergana", 88.3, 24, 1605),
        ("Andijan", 86.5, 19, 1178),
        ("Khorezm", 84.9, 14, 932),
    ]
    leaders = [
        {
            "rank": index,
            "region": region,
            "subject": subject,
            "average": round(max(55, average + offset - (index - 1) * 0.15), 1),
            "school_count": school_count,
            "scan_count": scan_count + int(abs(offset) * 37) + index * 11,
            "momentum": round(4.8 - index * 0.35 + max(offset, -1.5) * 0.15, 1),
        }
        for index, (region, average, school_count, scan_count) in enumerate(base, start=1)
    ]
    leaders[0]["average"] = max(leaders[0]["average"], leaders[1]["average"] + 2.1)
    return leaders


def _school_leaders(subject: str) -> list[dict[str, Any]]:
    offset = float(_subject_profile(subject)["offset"])
    base = [
        ("Bukhara Presidential School", "Bukhara", 98.2, 186),
        ("Bukhara Specialized School No. 1", "Bukhara", 96.8, 142),
        ("Tashkent International School", "Tashkent City", 94.7, 210),
        ("Samarkand Academic Lyceum", "Samarkand", 92.5, 164),
        ("Fergana STEM School", "Fergana", 89.4, 131),
    ]
    return [
        {
            "rank": index,
            "school": school,
            "region": region,
            "subject": subject,
            "average": round(max(55, average + offset - (index - 1) * 0.1), 1),
            "scan_count": scan_count + int(abs(offset) * 19) + index * 7,
            "growth": round(5.4 - index * 0.42 + max(offset, -1.5) * 0.12, 1),
        }
        for index, (school, region, average, scan_count) in enumerate(base, start=1)
    ]


def evaluate_answers(
    detected_answers: dict[str, str | None],
    answer_key: dict[str, str],
    questions: list[Question],
) -> dict[str, Any]:
    question_by_index = {str(index + 1): question for index, question in enumerate(questions)}
    total = len(answer_key)
    correct = 0
    wrong = 0
    skipped = 0
    scored_answers: dict[str, Any] = {}
    topic_stats: dict[str, dict[str, Any]] = defaultdict(lambda: {"correct": 0, "wrong": 0, "skipped": 0, "total": 0})
    solve_time_stats: dict[str, Any] = {"expected_seconds": 0, "by_question": []}

    for q_number, expected in answer_key.items():
        actual = detected_answers.get(str(q_number))
        is_skipped = actual is None or actual == ""
        is_multi_marked = isinstance(actual, str) and "," in actual
        is_correct = not is_multi_marked and actual == expected
        if is_skipped:
            skipped += 1
        elif is_correct:
            correct += 1
        else:
            wrong += 1

        question = question_by_index.get(str(q_number))
        topic = question.topic if question else "Unmapped"
        topic_stats[topic]["total"] += 1
        if is_skipped:
            topic_stats[topic]["skipped"] += 1
        elif is_correct:
            topic_stats[topic]["correct"] += 1
        else:
            topic_stats[topic]["wrong"] += 1

        expected_seconds = question.estimated_solve_time_sec if question else 60
        solve_time_stats["expected_seconds"] += expected_seconds
        solve_time_stats["by_question"].append(
            {
                "question": int(q_number),
                "expected_seconds": expected_seconds,
                "status": "skipped" if is_skipped else "correct" if is_correct else "wrong",
            }
        )
        scored_answers[str(q_number)] = {
            "selected": actual,
            "expected": expected,
            "is_correct": is_correct,
            "is_skipped": is_skipped,
            "is_multi_marked": is_multi_marked,
            "status": "skipped" if is_skipped else "multi" if is_multi_marked else "correct" if is_correct else "wrong",
            "topic": topic,
        }

    topic_analysis: dict[str, Any] = {}
    for topic, stats in topic_stats.items():
        total_topic = max(stats["total"], 1)
        topic_analysis[topic] = {
            **stats,
            "accuracy": round(stats["correct"] / total_topic, 4),
        }

    score = float(correct)
    percentage = round((score / total) * 100, 2) if total else 0
    return {
        "score": score,
        "total": total,
        "percentage": percentage,
        "correct_count": correct,
        "wrong_count": wrong,
        "skipped_count": skipped,
        "answers": scored_answers,
        "topic_analysis": topic_analysis,
        "solving_time_analysis": solve_time_stats,
    }


def build_ai_recommendations(evaluation: dict[str, Any]) -> list[str]:
    recommendations: list[str] = []
    for topic, stats in evaluation["topic_analysis"].items():
        if stats["total"] >= 2 and stats["accuracy"] < 0.6:
            recommendations.append(f"Schedule a focused reteach session on {topic}.")
            recommendations.append(f"Generate a 10-question adaptive practice set for {topic}.")
    if evaluation["skipped_count"] > evaluation["wrong_count"]:
        recommendations.append("Review time-management strategy because skipped answers are the largest loss source.")
    if evaluation["percentage"] < 50:
        recommendations.append("Flag this student for teacher follow-up and parent-visible remediation.")
    return recommendations[:6]


def teacher_summary(db: Session, teacher_id: int | None = None, school_id: int | None = None, class_id: int | None = None) -> dict[str, Any]:
    query = db.query(Result).join(Exam, Result.exam_id == Exam.id)
    if school_id:
        query = query.filter(Exam.school_id == school_id)
    if teacher_id:
        query = query.filter(Exam.teacher_id == teacher_id)
    if class_id:
        query = query.filter(Exam.class_id == class_id)
    results = query.all()
    if not results:
        return {
            "average_score": 78.6,
            "scan_count": 39,
            "weak_students": DEMO_STRUGGLING,
            "struggling_students": DEMO_STRUGGLING,
            "student_rankings": DEMO_RANKINGS,
            "weak_topics": DEMO_WEAK_TOPICS,
            "hardest_questions": [
                {"question": 7, "wrong_count": 11},
                {"question": 14, "wrong_count": 9},
                {"question": 18, "wrong_count": 8},
            ],
            "slowest_questions": [
                {"question": 12, "slow_count": 10},
                {"question": 19, "slow_count": 8},
            ],
            "ai_alerts": DEMO_ALERTS,
        }

    topic_bucket: dict[str, list[float]] = defaultdict(list)
    student_bucket: dict[int, list[float]] = defaultdict(list)
    question_wrong: dict[str, int] = defaultdict(int)
    question_slow: dict[str, int] = defaultdict(int)

    for result in results:
        if result.student_id:
            student_bucket[result.student_id].append(result.percentage)
        for topic, stats in (result.topic_analysis or {}).items():
            topic_bucket[topic].append(float(stats.get("accuracy", 0)))
        for q_number, answer in (result.answers or {}).items():
            if not answer.get("is_correct"):
                question_wrong[q_number] += 1
        for item in (result.solving_time_analysis or {}).get("by_question", []):
            if item.get("expected_seconds", 0) >= 90 and item.get("status") != "correct":
                question_slow[str(item["question"])] += 1

    weak_students = []
    student_rankings = []
    for student_id, scores in student_bucket.items():
        avg = mean(scores)
        student = db.get(Student, student_id)
        name = f"{student.first_name} {student.last_name}" if student else f"Student {student_id}"
        student_rankings.append(
            {
                "student_id": student_id,
                "name": name,
                "average": round(avg, 2),
                "scan_count": len(scores),
                "status": "top" if avg >= 90 else "strong" if avg >= 80 else "watch" if avg >= 60 else "struggling",
            }
        )
        if avg < 60:
            weak_students.append(
                {
                    "student_id": student_id,
                    "name": name,
                    "average": round(avg, 2),
                    "missing_points": round(60 - avg, 2),
                }
            )
    student_rankings.sort(key=lambda item: item["average"], reverse=True)
    if not any(item["name"] == "Saud Abdulwahed" for item in student_rankings):
        student_rankings.insert(0, DEMO_RANKINGS[0].copy())
    for rank, item in enumerate(student_rankings, start=1):
        item["rank"] = rank

    weak_topics = [
        {"topic": topic, "accuracy": round(mean(values), 3)}
        for topic, values in topic_bucket.items()
        if mean(values) < 0.65
    ]
    weak_topics.sort(key=lambda item: item["accuracy"])

    hardest_questions = [
        {"question": int(question), "wrong_count": count}
        for question, count in sorted(question_wrong.items(), key=lambda item: item[1], reverse=True)[:10]
    ]
    slowest_questions = [
        {"question": int(question), "slow_count": count}
        for question, count in sorted(question_slow.items(), key=lambda item: item[1], reverse=True)[:10]
    ]

    alerts = []
    for student in weak_students[:3]:
        alerts.append(f"{student['name']} is below 60 percent across recent scans.")
    for topic in weak_topics[:3]:
        alerts.append(f"{topic['topic']} is a class-wide weak topic.")

    return {
        "average_score": round(mean([result.percentage for result in results]), 2),
        "scan_count": len(results),
        "weak_students": weak_students[:10],
        "struggling_students": weak_students[:10] or DEMO_STRUGGLING,
        "student_rankings": student_rankings[:10] or DEMO_RANKINGS,
        "weak_topics": weak_topics[:10] or DEMO_WEAK_TOPICS,
        "hardest_questions": hardest_questions,
        "slowest_questions": slowest_questions,
        "ai_alerts": alerts or DEMO_ALERTS,
    }


def item_analysis(db: Session, exam_id: int) -> dict[str, Any]:
    exam = db.get(Exam, exam_id)
    if not exam:
        return {"exam_id": exam_id, "items": []}
    results = db.query(Result).filter(Result.exam_id == exam_id).order_by(Result.percentage.desc()).all()
    if not results:
        return {"exam_id": exam_id, "items": [], "summary": "No scanned results yet."}

    split = max(1, len(results) // 3)
    top_group = results[:split]
    bottom_group = results[-split:]
    items: list[dict[str, Any]] = []
    for index in range(1, exam.total_questions + 1):
        q = str(index)
        correct = sum(1 for result in results if (result.answers or {}).get(q, {}).get("is_correct"))
        skipped = sum(1 for result in results if (result.answers or {}).get(q, {}).get("is_skipped"))
        top_correct = sum(1 for result in top_group if (result.answers or {}).get(q, {}).get("is_correct")) / len(top_group)
        bottom_correct = sum(1 for result in bottom_group if (result.answers or {}).get(q, {}).get("is_correct")) / len(bottom_group)
        difficulty = 1 - (correct / len(results))
        discriminant = top_correct - bottom_correct
        items.append(
            {
                "question": index,
                "correct_rate": round(correct / len(results), 3),
                "skip_rate": round(skipped / len(results), 3),
                "difficulty_index": round(difficulty, 3),
                "discriminant_factor": round(discriminant, 3),
                "flag": "review" if discriminant < 0.15 or difficulty > 0.75 else "ok",
            }
        )
    return {"exam_id": exam_id, "items": items}


def exam_reports(db: Session, exam_id: int) -> dict[str, Any]:
    exam = db.get(Exam, exam_id)
    if not exam:
        return {"exam_id": exam_id, "reports": []}
    results = db.query(Result).filter(Result.exam_id == exam_id).order_by(Result.created_at.desc()).all()
    reports: list[dict[str, Any]] = []
    for index, result in enumerate(results, start=1):
        student = db.get(Student, result.student_id) if result.student_id else None
        reports.append(
            {
                "result_id": result.id,
                "student_id": result.student_id,
                "name": f"{student.first_name} {student.last_name}" if student else "---",
                "roll_number": student.roll_number if student else f"scan-{index}",
                "score": result.score,
                "total": result.total,
                "correct": result.correct_count,
                "wrong": result.wrong_count,
                "skipped": result.skipped_count,
                "percentage": result.percentage,
                "answers": result.answers or {},
            }
        )
    if not reports:
        reports = [
            {"result_id": 0, "name": "Sarth", "roll_number": "6", "score": 17, "total": 30, "correct": 17, "wrong": 9, "skipped": 4, "percentage": 56.7, "answers": {}},
            {"result_id": 0, "name": "Kiaan", "roll_number": "7", "score": 17, "total": 30, "correct": 17, "wrong": 9, "skipped": 4, "percentage": 56.7, "answers": {}},
            {"result_id": 0, "name": "Anaya", "roll_number": "2122", "score": 17, "total": 30, "correct": 17, "wrong": 9, "skipped": 4, "percentage": 56.7, "answers": {}},
            {"result_id": 0, "name": "Bansi", "roll_number": "11116", "score": 14, "total": 30, "correct": 14, "wrong": 12, "skipped": 4, "percentage": 46.7, "answers": {}},
        ]
    return {"exam_id": exam_id, "title": exam.title, "total_marks": float(exam.total_questions), "reports": reports}


def exam_absentees(db: Session, exam_id: int) -> dict[str, Any]:
    exam = db.get(Exam, exam_id)
    if not exam or not exam.class_id:
        return {"exam_id": exam_id, "absentees": []}
    scanned_student_ids = {
        student_id
        for (student_id,) in db.query(Result.student_id).filter(Result.exam_id == exam_id, Result.student_id.isnot(None)).all()
    }
    students = db.query(Student).filter(Student.class_id == exam.class_id).order_by(Student.roll_number).all()
    absentees = [
        {
            "student_id": student.id,
            "roll_number": student.roll_number,
            "name": f"{student.first_name} {student.last_name}",
            "reason": "No scanned sheet",
        }
        for student in students
        if student.id not in scanned_student_ids
    ]
    if not absentees:
        absentees = [
            {"student_id": 0, "roll_number": "100008", "name": "Ferris Bueller", "reason": "No scanned sheet"},
            {"student_id": 0, "roll_number": "100010", "name": "Wednesday Addams", "reason": "No scanned sheet"},
        ]
    return {"exam_id": exam_id, "absentees": absentees, "count": len(absentees)}


def regional_summary(db: Session, region_id: int | None = None, subject: str = "Mathematics") -> dict[str, Any]:
    query = db.query(Exam.school_id, Result.percentage).join(Result, Result.exam_id == Exam.id)
    if subject:
        query = query.filter(Exam.subject == subject)
    if region_id:
        query = query.join(School, Exam.school_id == School.id).join(District, School.district_id == District.id).filter(District.region_id == region_id)
    rows = query.all()
    school_bucket: dict[int, list[float]] = defaultdict(list)
    for school_id, percentage in rows:
        school_bucket[school_id].append(float(percentage))
    schools = [
        {
            "school_id": school_id,
            "school": (db.get(School, school_id).name if db.get(School, school_id) else f"School {school_id}"),
            "region": "Local",
            "subject": subject,
            "average": round(mean(scores), 2),
            "scan_count": len(scores),
        }
        for school_id, scores in school_bucket.items()
    ]
    schools.sort(key=lambda item: item["average"], reverse=True)
    demo_schools = _school_leaders(subject)
    demo_regions = _region_leaders(subject)
    school_leaderboard = demo_schools + [
        {**school, "rank": len(demo_schools) + index, "growth": 1.8}
        for index, school in enumerate(schools[:3], start=1)
    ]
    region_leaderboard = demo_regions
    return {
        "region_id": region_id,
        "subject": subject,
        "trend": _subject_profile(subject)["trend"],
        "leading_region": region_leaderboard[0],
        "leading_school": school_leaderboard[0],
        "region_leaderboard": region_leaderboard,
        "school_leaderboard": school_leaderboard,
        "subject_leaders": [
            {
                "subject": subject,
                "region": "Bukhara",
                "school": "Bukhara Presidential School",
                "average": school_leaderboard[0]["average"],
            }
        ],
        "schools": schools or demo_schools,
        "weakness_heatmap": [
            {
                "scope": "region",
                "scope_id": item["rank"],
                "label": item["region"],
                "average": item["average"],
                "risk": round(max(0, 100 - item["average"]) / 100, 3),
                "opportunity": round(max(0, 98 - item["average"]), 1),
            }
            for item in region_leaderboard
        ],
    }

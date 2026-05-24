from app.analytics.engine import evaluate_answers


class QuestionStub:
    def __init__(self, topic, estimated_solve_time_sec=60):
        self.topic = topic
        self.estimated_solve_time_sec = estimated_solve_time_sec


def test_evaluate_answers_counts_correct_wrong_and_skipped():
    result = evaluate_answers(
        {"1": "A", "2": "C", "3": None},
        {"1": "A", "2": "B", "3": "D"},
        [QuestionStub("Algebra"), QuestionStub("Algebra"), QuestionStub("Geometry")],
    )
    assert result["correct_count"] == 1
    assert result["wrong_count"] == 1
    assert result["skipped_count"] == 1
    assert result["percentage"] == 33.33
    assert result["topic_analysis"]["Algebra"]["accuracy"] == 0.5


def test_evaluate_answers_treats_multi_mark_as_wrong():
    result = evaluate_answers(
        {"1": "A,B"},
        {"1": "A"},
        [QuestionStub("Algebra")],
    )
    assert result["correct_count"] == 0
    assert result["wrong_count"] == 1
    assert result["answers"]["1"]["is_multi_marked"] is True

from app.omr.scanner import OMRScanner
import cv2
import numpy as np


def test_answer_bubble_template_stays_inside_normalized_page():
    scanner = OMRScanner()
    for question in range(1, 81):
        for bubble in scanner._answer_bubbles(question, 80, ["A", "B", "C", "D", "E"]):
            assert 0 < bubble.cx < scanner.template.width
            assert 0 < bubble.cy < scanner.template.height


def test_scanner_reads_five_option_answers_from_template_coordinates():
    scanner = OMRScanner(fill_threshold=0.38)
    threshold = np.zeros((scanner.template.height, scanner.template.width), dtype=np.uint8)
    expected = {"1": "A", "2": "B", "3": "E", "4": None}
    for question, selected in expected.items():
        if selected is None:
            continue
        bubble = next(
            item
            for item in scanner._answer_bubbles(int(question), 4, ["A", "B", "C", "D", "E"])
            if item.label == selected
        )
        cv2.circle(threshold, (bubble.cx, bubble.cy), bubble.radius, 255, -1)

    answers, marks = scanner._read_answers(threshold, 4, 5)

    assert answers == expected
    assert marks["1"]["status"] == "marked"
    assert marks["4"]["status"] == "blank_or_uncertain"


def test_scanner_ignores_blank_printed_bubble_outlines():
    scanner = OMRScanner(fill_threshold=0.34)
    threshold = np.zeros((scanner.template.height, scanner.template.width), dtype=np.uint8)
    for question in range(1, 6):
        for bubble in scanner._answer_bubbles(question, 5, ["A", "B", "C", "D", "E"]):
            cv2.circle(threshold, (bubble.cx, bubble.cy), bubble.radius, 255, 2)

    answers, marks = scanner._read_answers(threshold, 5, ["A", "B", "C", "D", "E"])

    assert answers == {str(question): None for question in range(1, 6)}
    assert all(item["status"] == "blank_or_uncertain" for item in marks.values())


def test_scanner_reads_true_false_answers_from_template_coordinates():
    scanner = OMRScanner(fill_threshold=0.38)
    threshold = np.zeros((scanner.template.height, scanner.template.width), dtype=np.uint8)
    expected = {"1": "True", "2": "False", "3": None}
    for question, selected in expected.items():
        if selected is None:
            continue
        bubble = next(
            item
            for item in scanner._answer_bubbles(int(question), 3, ["True", "False"])
            if item.label == selected
        )
        cv2.circle(threshold, (bubble.cx, bubble.cy), bubble.radius, 255, -1)

    answers, marks = scanner._read_answers(threshold, 3, ["True", "False"])

    assert answers == expected
    assert marks["1"]["status"] == "marked"
    assert marks["2"]["status"] == "marked"


def test_scanner_reads_hybrid_demo_sheet_coordinates():
    scanner = OMRScanner(fill_threshold=0.34)
    threshold = np.zeros((scanner.template.height, scanner.template.width), dtype=np.uint8)
    selections = {"1": "A", "15": "E", "16": "False", "20": "False"}
    for question, selected in selections.items():
        bubble = next(
            item
            for item in scanner._hybrid_answer_bubbles(int(question))
            if item.label == selected
        )
        cv2.circle(threshold, (bubble.cx, bubble.cy), bubble.radius, 255, -1)

    answers, marks = scanner._read_hybrid_answers(threshold, 20)

    assert answers["1"] == "A"
    assert answers["15"] == "E"
    assert answers["16"] == "False"
    assert answers["20"] == "False"
    assert answers["2"] is None
    assert marks["16"]["status"] == "marked"

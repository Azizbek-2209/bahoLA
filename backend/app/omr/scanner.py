from dataclasses import dataclass
from typing import Any

import cv2
import numpy as np


@dataclass(frozen=True)
class Bubble:
    label: str
    cx: int
    cy: int
    radius: int


@dataclass(frozen=True)
class SheetTemplate:
    width: int = 1200
    height: int = 1600
    roll_digits: int = 6
    max_questions: int = 200
    options_count: int = 4
    answer_columns: int = 2


class OMRScanner:
    def __init__(self, template: SheetTemplate | None = None, fill_threshold: float = 0.34):
        self.template = template or SheetTemplate()
        self.fill_threshold = fill_threshold

    def process_image(
        self,
        image_bytes: bytes,
        total_questions: int,
        options_count: int = 4,
        sheet_mode: str = "mcq",
        numeric_digits: int = 6,
    ) -> dict[str, Any]:
        image_array = np.frombuffer(image_bytes, np.uint8)
        image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
        if image is None:
            raise ValueError("Could not decode image")
        warped, paper_confidence = self._warp_to_template(image)
        threshold = self._threshold(warped)
        if sheet_mode == "hybrid":
            answers, answer_marks = self._read_hybrid_answers(threshold, total_questions)
        elif sheet_mode == "numeric":
            answers, answer_marks = self._read_numeric_answers(threshold, total_questions, numeric_digits)
        else:
            options = ["True", "False"] if sheet_mode == "true_false" else [chr(ord("A") + i) for i in range(options_count)]
            answers, answer_marks = self._read_answers(threshold, total_questions, options)
        roll_number, roll_marks = self._read_roll_number(threshold)
        answer_confidence = self._answer_confidence(answer_marks)
        confidence = round((paper_confidence * 0.45) + (answer_confidence * 0.55), 4)
        return {
            "roll_number": roll_number,
            "answers": answers,
            "confidence": confidence,
            "raw_marks": {"answers": answer_marks, "roll_number": roll_marks, "paper": paper_confidence},
        }

    def _warp_to_template(self, image: np.ndarray) -> tuple[np.ndarray, float]:
        marker_warp = self._warp_by_registration_marks(image)
        if marker_warp is not None:
            return marker_warp

        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        blurred = cv2.GaussianBlur(gray, (5, 5), 0)
        edged = cv2.Canny(blurred, 60, 180)
        contours, _ = cv2.findContours(edged, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        contours = sorted(contours, key=cv2.contourArea, reverse=True)[:8]
        h, w = image.shape[:2]
        image_area = float(h * w)

        for contour in contours:
            perimeter = cv2.arcLength(contour, True)
            approx = cv2.approxPolyDP(contour, 0.02 * perimeter, True)
            area = cv2.contourArea(approx)
            if len(approx) == 4 and area > image_area * 0.25:
                points = self._order_points(approx.reshape(4, 2).astype("float32"))
                target = np.array(
                    [
                        [0, 0],
                        [self.template.width - 1, 0],
                        [self.template.width - 1, self.template.height - 1],
                        [0, self.template.height - 1],
                    ],
                    dtype="float32",
                )
                matrix = cv2.getPerspectiveTransform(points, target)
                warped = cv2.warpPerspective(image, matrix, (self.template.width, self.template.height))
                return warped, min(1.0, area / (image_area * 0.75))

        resized = cv2.resize(image, (self.template.width, self.template.height))
        return resized, 0.62

    def _warp_by_registration_marks(self, image: np.ndarray) -> tuple[np.ndarray, float] | None:
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        blurred = cv2.GaussianBlur(gray, (5, 5), 0)
        _, threshold = cv2.threshold(blurred, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)
        kernel = np.ones((3, 3), np.uint8)
        threshold = cv2.morphologyEx(threshold, cv2.MORPH_CLOSE, kernel, iterations=2)
        contours, _ = cv2.findContours(threshold, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        h, w = image.shape[:2]
        image_area = float(h * w)
        candidates: list[tuple[float, float, float]] = []
        for contour in contours:
            area = cv2.contourArea(contour)
            if area < image_area * 0.00015 or area > image_area * 0.025:
                continue
            x, y, bw, bh = cv2.boundingRect(contour)
            aspect = bw / max(bh, 1)
            fill = area / max(bw * bh, 1)
            if 0.65 <= aspect <= 1.45 and fill >= 0.45:
                candidates.append((x + bw / 2, y + bh / 2, area))
        if len(candidates) < 4:
            return None

        quadrants = [
            [item for item in candidates if item[0] < w * 0.4 and item[1] < h * 0.4],
            [item for item in candidates if item[0] > w * 0.6 and item[1] < h * 0.4],
            [item for item in candidates if item[0] > w * 0.6 and item[1] > h * 0.6],
            [item for item in candidates if item[0] < w * 0.4 and item[1] > h * 0.6],
        ]
        if any(not quadrant for quadrant in quadrants):
            return None
        corner_refs = [(0, 0), (w, 0), (w, h), (0, h)]
        source = []
        areas = []
        for quadrant, ref in zip(quadrants, corner_refs):
            chosen = min(quadrant, key=lambda item: (item[0] - ref[0]) ** 2 + (item[1] - ref[1]) ** 2)
            source.append([chosen[0], chosen[1]])
            areas.append(chosen[2])
        marker_x = 63
        marker_y = 59
        target = np.array(
            [
                [marker_x, marker_y],
                [self.template.width - marker_x, marker_y],
                [self.template.width - marker_x, self.template.height - marker_y],
                [marker_x, self.template.height - marker_y],
            ],
            dtype="float32",
        )
        matrix = cv2.getPerspectiveTransform(np.array(source, dtype="float32"), target)
        warped = cv2.warpPerspective(image, matrix, (self.template.width, self.template.height))
        area_cv = float(np.std(areas) / max(np.mean(areas), 1))
        confidence = max(0.72, min(0.98, 0.95 - area_cv * 0.2))
        return warped, round(confidence, 4)

    @staticmethod
    def _order_points(points: np.ndarray) -> np.ndarray:
        rect = np.zeros((4, 2), dtype="float32")
        summed = points.sum(axis=1)
        rect[0] = points[np.argmin(summed)]
        rect[2] = points[np.argmax(summed)]
        diff = np.diff(points, axis=1)
        rect[1] = points[np.argmin(diff)]
        rect[3] = points[np.argmax(diff)]
        return rect

    @staticmethod
    def _threshold(image: np.ndarray) -> np.ndarray:
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        blurred = cv2.GaussianBlur(gray, (3, 3), 0)
        threshold = cv2.adaptiveThreshold(
            blurred,
            255,
            cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
            cv2.THRESH_BINARY_INV,
            31,
            8,
        )
        kernel = np.ones((2, 2), np.uint8)
        return cv2.morphologyEx(threshold, cv2.MORPH_OPEN, kernel)

    def _read_answers(self, threshold: np.ndarray, total_questions: int, options: list[str] | int) -> tuple[dict[str, str | None], dict[str, Any]]:
        total_questions = min(total_questions, self.template.max_questions)
        if isinstance(options, int):
            options = [chr(ord("A") + i) for i in range(options)]
        answers: dict[str, str | None] = {}
        marks: dict[str, Any] = {}
        for question in range(1, total_questions + 1):
            bubbles = self._answer_bubbles(question, total_questions, options)
            readings = {bubble.label: self._fill_ratio(threshold, bubble) for bubble in bubbles}
            selected, status, best_score, second_score, dynamic_threshold = self._select_answer(readings)
            answers[str(question)] = selected
            marks[str(question)] = {
                "readings": {key: round(value, 4) for key, value in readings.items()},
                "selected": answers[str(question)],
                "margin": round(best_score - second_score, 4),
                "threshold": round(dynamic_threshold, 4),
                "status": status,
                "manual_review": status != "marked",
            }
        return answers, marks

    def _read_hybrid_answers(self, threshold: np.ndarray, total_questions: int) -> tuple[dict[str, str | None], dict[str, Any]]:
        answers: dict[str, str | None] = {}
        marks: dict[str, Any] = {}
        for question in range(1, min(total_questions, 20) + 1):
            bubbles = self._hybrid_answer_bubbles(question)
            readings = {bubble.label: self._fill_ratio(threshold, bubble) for bubble in bubbles}
            selected, status, best_score, second_score, dynamic_threshold = self._select_answer(readings)
            answers[str(question)] = selected
            marks[str(question)] = {
                "readings": {key: round(value, 4) for key, value in readings.items()},
                "selected": selected,
                "margin": round(best_score - second_score, 4),
                "threshold": round(dynamic_threshold, 4),
                "status": status,
                "manual_review": status != "marked",
            }
        for question in range(21, total_questions + 1):
            answers[str(question)] = None
            marks[str(question)] = {"selected": None, "note": "hybrid demo sheet supports 20 questions"}
        return answers, marks

    @staticmethod
    def _select_answer(readings: dict[str, float]) -> tuple[str | None, str, float, float, float]:
        sorted_readings = sorted(readings.items(), key=lambda item: item[1], reverse=True)
        best_label, best_score = sorted_readings[0]
        second_score = sorted_readings[1][1] if len(sorted_readings) > 1 else 0
        scores = np.array(list(readings.values()), dtype=np.float32)
        baseline = float(np.median(scores))
        spread = float(np.std(scores))
        dynamic_threshold = max(0.28, min(0.5, baseline + max(0.08, spread * 1.35)))
        margin_threshold = 0.045 if best_score >= 0.32 else 0.065
        selected_labels = [
            label
            for label, score in readings.items()
            if score >= dynamic_threshold and best_score - score <= 0.075
        ]
        if len(selected_labels) == 1 and best_score - second_score >= margin_threshold:
            return best_label, "marked", best_score, second_score, dynamic_threshold
        if len(selected_labels) > 1:
            return ",".join(sorted(selected_labels)), "multi_marked", best_score, second_score, dynamic_threshold
        return None, "blank_or_uncertain", best_score, second_score, dynamic_threshold

    def _answer_bubbles(self, question: int, total_questions: int, options: list[str]) -> list[Bubble]:
        column_count = 1 if len(options) > 5 else (self.template.answer_columns if total_questions > 30 else 1)
        per_column = int(np.ceil(total_questions / column_count))
        column = (question - 1) // per_column
        row = (question - 1) % per_column
        left_margin = 110
        column_width = 520
        top = 600
        bottom = 1480
        row_gap = 42 if per_column <= 1 else min(42, max(24, int((bottom - top) / max(per_column - 1, 1))))
        x_base = left_margin + column * column_width
        y = top + row * row_gap
        return [Bubble(option, x_base + 140 + idx * 62, y, 16) for idx, option in enumerate(options)]

    @staticmethod
    def _hybrid_answer_bubbles(question: int) -> list[Bubble]:
        if question <= 15:
            y = 600 + (question - 1) * 42
            return [Bubble(option, 250 + idx * 62, y, 16) for idx, option in enumerate(["A", "B", "C", "D", "E"])]
        y = 600 + (question - 16) * 58
        return [Bubble(option, 840 + idx * 62, y, 16) for idx, option in enumerate(["True", "False"])]

    def _read_roll_number(self, threshold: np.ndarray) -> tuple[str, dict[str, Any]]:
        digits: list[str] = []
        marks: dict[str, Any] = {}
        for digit_index in range(self.template.roll_digits):
            readings: dict[str, float] = {}
            for value in range(10):
                bubble = self._roll_bubble(digit_index, value)
                readings[str(value)] = self._fill_ratio(threshold, bubble)
            sorted_readings = sorted(readings.items(), key=lambda item: item[1], reverse=True)
            best_digit, best_score = sorted_readings[0]
            second_score = sorted_readings[1][1]
            selected = best_digit if best_score >= self.fill_threshold and best_score - second_score >= 0.08 else ""
            digits.append(selected)
            marks[str(digit_index + 1)] = {
                "selected": selected,
                "readings": {key: round(value, 4) for key, value in readings.items()},
            }
        roll = "".join(digit for digit in digits if digit != "")
        return roll or None, marks

    def _read_numeric_answers(self, threshold: np.ndarray, total_questions: int, numeric_digits: int) -> tuple[dict[str, str | None], dict[str, Any]]:
        answers: dict[str, str | None] = {}
        marks: dict[str, Any] = {}
        questions_per_page = min(total_questions, 15)
        for question in range(1, questions_per_page + 1):
            digits: list[str] = []
            digit_marks: dict[str, Any] = {}
            for digit_index in range(numeric_digits):
                readings: dict[str, float] = {}
                for value in range(10):
                    bubble = self._numeric_bubble(question, digit_index, value)
                    readings[str(value)] = self._fill_ratio(threshold, bubble)
                sorted_readings = sorted(readings.items(), key=lambda item: item[1], reverse=True)
                best_digit, best_score = sorted_readings[0]
                second_score = sorted_readings[1][1]
                selected = best_digit if best_score >= self.fill_threshold and best_score - second_score >= 0.08 else ""
                digits.append(selected)
                digit_marks[str(digit_index + 1)] = {
                    "selected": selected,
                    "readings": {key: round(value, 4) for key, value in readings.items()},
                    "margin": round(best_score - second_score, 4),
                }
            answer = "".join(digits).strip()
            answers[str(question)] = answer or None
            marks[str(question)] = {"digits": digit_marks, "selected": answers[str(question)]}
        for question in range(questions_per_page + 1, total_questions + 1):
            answers[str(question)] = None
            marks[str(question)] = {"selected": None, "note": "scan additional page"}
        return answers, marks

    @staticmethod
    def _roll_bubble(digit_index: int, value: int) -> Bubble:
        return Bubble(str(value), 190 + digit_index * 54, 260 + value * 27, 11)

    @staticmethod
    def _numeric_bubble(question: int, digit_index: int, value: int) -> Bubble:
        offset = question - 1
        col = offset % 3
        row = offset // 3
        x_base = 90 + col * 340
        y_base = 605 + row * 330
        return Bubble(str(value), x_base + 42 + digit_index * 54, y_base + value * 27, 11)

    @staticmethod
    def _fill_ratio(threshold: np.ndarray, bubble: Bubble) -> float:
        mask = np.zeros(threshold.shape[:2], dtype="uint8")
        inner_radius = max(4, int(bubble.radius * 0.58))
        cv2.circle(mask, (bubble.cx, bubble.cy), inner_radius, 255, -1)
        total = cv2.countNonZero(mask)
        if total == 0:
            return 0
        filled = cv2.countNonZero(cv2.bitwise_and(threshold, threshold, mask=mask))
        return float(filled / total)

    @staticmethod
    def _answer_confidence(answer_marks: dict[str, Any]) -> float:
        if not answer_marks:
            return 0
        margins = [item.get("margin", 0) for item in answer_marks.values()]
        selected_count = sum(1 for item in answer_marks.values() if item.get("selected"))
        margin_score = min(1.0, float(np.mean(margins)) * 4) if margins else 0
        selection_score = selected_count / max(len(answer_marks), 1)
        return round((margin_score * 0.7) + (selection_score * 0.3), 4)

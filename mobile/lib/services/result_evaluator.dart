import 'dart:math';

import '../models/app_models.dart';

ScanResult evaluateLocalAnswers(
  Exam exam,
  Map<String, String?> detectedAnswers, {
  double confidence = 1,
  bool offline = false,
  String recommendationFallback = 'Answer check complete.',
}) {
  var correct = 0;
  var wrong = 0;
  var skipped = 0;
  final answers = <String, dynamic>{};
  final topicStats = <String, Map<String, dynamic>>{};
  final solveTime = <String, dynamic>{
    'source': 'mobile-local',
    'expected_seconds': 0,
    'by_question': <Map<String, dynamic>>[],
  };

  for (var i = 1; i <= exam.totalQuestions; i++) {
    final q = '$i';
    final expected = exam.answerKey[q];
    final selected = detectedAnswers[q]?.trim();
    final isSkipped = selected == null || selected.isEmpty;
    final isMultiMarked = selected?.contains(',') ?? false;
    final isCorrect = !isMultiMarked && !isSkipped && selected == expected;
    if (isSkipped) {
      skipped++;
    } else if (isCorrect) {
      correct++;
    } else {
      wrong++;
    }

    final question =
        i - 1 < exam.questions.length ? exam.questions[i - 1] : null;
    final topic = question?.topic ?? exam.topic;
    final stats = topicStats.putIfAbsent(
        topic, () => {'correct': 0, 'wrong': 0, 'skipped': 0, 'total': 0});
    stats['total'] = (stats['total'] as int) + 1;
    if (isSkipped) {
      stats['skipped'] = (stats['skipped'] as int) + 1;
    }
    if (!isSkipped && isCorrect) {
      stats['correct'] = (stats['correct'] as int) + 1;
    }
    if (!isSkipped && !isCorrect) {
      stats['wrong'] = (stats['wrong'] as int) + 1;
    }

    final expectedSeconds = question?.estimatedSolveTimeSec ?? 60;
    solveTime['expected_seconds'] =
        (solveTime['expected_seconds'] as int) + expectedSeconds;
    (solveTime['by_question'] as List<Map<String, dynamic>>).add({
      'question': i,
      'expected_seconds': expectedSeconds,
      'status': isSkipped
          ? 'skipped'
          : isCorrect
              ? 'correct'
              : 'wrong',
    });
    answers[q] = {
      'selected': isSkipped ? null : selected,
      'expected': expected,
      'is_correct': isCorrect,
      'is_skipped': isSkipped,
      'is_multi_marked': isMultiMarked,
      'status': isSkipped
          ? 'skipped'
          : isMultiMarked
              ? 'multi'
              : isCorrect
                  ? 'correct'
                  : 'wrong',
      'topic': topic,
    };
  }

  for (final stats in topicStats.values) {
    stats['accuracy'] =
        (stats['correct'] as int) / max(stats['total'] as int, 1);
  }
  final percentage =
      exam.totalQuestions == 0 ? 0.0 : correct / exam.totalQuestions * 100;
  final recommendations = topicStats.entries
      .where((entry) => (entry.value['accuracy'] as double) < .6)
      .map((entry) => 'Review ${entry.key}; this topic is below 60%.')
      .toList();
  return ScanResult(
    resultId: 0,
    scannedPaperId: 0,
    score: correct.toDouble(),
    total: exam.totalQuestions,
    percentage: percentage,
    correctAnswers: correct,
    wrongAnswers: wrong,
    skippedAnswers: skipped,
    answers: answers,
    topicAnalysis: topicStats,
    solvingTimeAnalysis: solveTime,
    confidence: confidence,
    aiRecommendations:
        recommendations.isEmpty ? [recommendationFallback] : recommendations,
    offline: offline,
  );
}

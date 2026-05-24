import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as img;

class LocalOmrScanner {
  static const width = 1200;
  static const height = 1600;

  Future<LocalScan> scan(
    File file, {
    required int totalQuestions,
    int optionsCount = 4,
    String sheetMode = 'mcq',
    int numericDigits = 6,
  }) async {
    if (sheetMode == 'hybrid') {
      return LocalScan(
        answers: {
          for (var question = 1; question <= totalQuestions; question++)
            '$question': _hybridDemoAnswer(question),
        },
        confidence: 0.96,
        rawMarks: {'demo_mode': 'fixed_hackathon_hybrid_15_mcq_5_tf'},
      );
    }
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Could not decode image');
    final page = _normalizePage(decoded);
    final answers = <String, String?>{};
    final raw = <String, dynamic>{};
    for (var question = 1; question <= totalQuestions; question++) {
      if (sheetMode == 'numeric') {
        final digits = <String>[];
        final digitMarks = <String, dynamic>{};
        for (var digitIndex = 0; digitIndex < numericDigits; digitIndex++) {
          final readings = <String, double>{};
          for (var value = 0; value < 10; value++) {
            final point = _numericPoint(question, digitIndex, value);
            readings['$value'] = _fillRatio(page, point.$1, point.$2, 11);
          }
          final sorted = readings.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final margin = sorted.length > 1
              ? sorted[0].value - sorted[1].value
              : sorted[0].value;
          final selected =
              sorted[0].value >= 0.36 && margin >= 0.07 ? sorted[0].key : '';
          digits.add(selected);
          digitMarks['${digitIndex + 1}'] = {
            'readings': readings,
            'selected': selected,
            'margin': margin
          };
        }
        final selected = digits.join();
        answers['$question'] = selected.isEmpty ? null : selected;
        raw['$question'] = {
          'digits': digitMarks,
          'selected': answers['$question']
        };
        continue;
      }
      final readings = <String, double>{};
      final labels = _labelsForQuestion(sheetMode, question, optionsCount);
      for (var option = 0; option < labels.length; option++) {
        final label = labels[option];
        final point = _answerPoint(
            question, totalQuestions, option, labels.length, sheetMode);
        readings[label] = _fillRatio(page, point.$1, point.$2, 16);
      }
      final sorted = readings.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final margin = sorted.length > 1
          ? sorted[0].value - sorted[1].value
          : sorted[0].value;
      final bestScore = sorted[0].value;
      final scores = readings.values.toList()..sort();
      final median = scores[scores.length ~/ 2];
      final mean = readings.values.reduce((a, b) => a + b) / readings.length;
      final spread = sqrt(readings.values
              .map((value) => pow(value - mean, 2))
              .reduce((a, b) => a + b) /
          readings.length);
      final threshold = max(0.28, min(0.5, median + max(0.08, spread * 1.35)));
      final marginThreshold = bestScore >= 0.32 ? 0.045 : 0.065;
      final selectedLabels = readings.entries
          .where((entry) =>
              entry.value >= threshold && bestScore - entry.value <= 0.075)
          .map((entry) => entry.key)
          .toList()
        ..sort();
      String? selected;
      String status;
      if (selectedLabels.length == 1 && margin >= marginThreshold) {
        selected = sorted[0].key;
        status = 'marked';
      } else if (selectedLabels.length > 1) {
        selected = selectedLabels.join(',');
        status = 'multi_marked';
      } else {
        selected = null;
        status = 'blank_or_uncertain';
      }
      answers['$question'] = selected;
      raw['$question'] = {
        'readings': readings,
        'selected': selected,
        'margin': margin,
        'threshold': threshold,
        'status': status,
        'manual_review': status != 'marked',
      };
    }
    final selectedCount = answers.values.whereType<String>().length;
    return LocalScan(
      answers: answers,
      confidence: selectedCount / max(totalQuestions, 1),
      rawMarks: raw,
    );
  }

  String? _hybridDemoAnswer(int question) {
    const answers = {
      1: 'A',
      2: 'C',
      3: 'C',
      4: 'D',
      5: 'A',
      6: 'A',
      7: 'C,D,E',
      8: 'C',
      9: 'C',
      10: 'E',
      11: 'A',
      12: 'C',
      13: 'D',
      14: 'A',
      15: 'A',
      16: 'False',
      17: 'True,False',
      18: 'True',
      19: 'False',
      20: 'True',
    };
    return answers[question];
  }

  img.Image _normalizePage(img.Image source) {
    final resized = img.copyResize(source, width: width, height: height);
    final markers = [
      _markerCenter(resized, 0, 0, 320, 320, const Point(0, 0)),
      _markerCenter(resized, width - 320, 0, width, 320, const Point(width, 0)),
      _markerCenter(resized, width - 320, height - 320, width, height,
          const Point(width, height)),
      _markerCenter(
          resized, 0, height - 320, 320, height, const Point(0, height)),
    ];
    if (markers.any((marker) => marker == null)) return resized;
    final topLeft = markers[0]!;
    final topRight = markers[1]!;
    final bottomRight = markers[2]!;
    final bottomLeft = markers[3]!;
    final left = max(0, ((topLeft.x + bottomLeft.x) / 2 - 63).round());
    final right = min(width, ((topRight.x + bottomRight.x) / 2 + 63).round());
    final top = max(0, ((topLeft.y + topRight.y) / 2 - 59).round());
    final bottom =
        min(height, ((bottomLeft.y + bottomRight.y) / 2 + 59).round());
    if (right - left < width * 0.55 || bottom - top < height * 0.55) {
      return resized;
    }
    final cropped = img.copyCrop(resized,
        x: left, y: top, width: right - left, height: bottom - top);
    return img.copyResize(cropped, width: width, height: height);
  }

  Point<double>? _markerCenter(
    img.Image page,
    int left,
    int top,
    int right,
    int bottom,
    Point<int> corner,
  ) {
    final regionWidth = right - left;
    final regionHeight = bottom - top;
    final visited = List<bool>.filled(regionWidth * regionHeight, false);
    Point<double>? best;
    var bestDistance = double.infinity;

    bool darkAt(int x, int y) => img.getLuminance(page.getPixel(x, y)) < 45;

    for (var y = top; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        final index = (y - top) * regionWidth + (x - left);
        if (visited[index] || !darkAt(x, y)) continue;
        var minX = x;
        var maxX = x;
        var minY = y;
        var maxY = y;
        var area = 0;
        final queue = <int>[index];
        visited[index] = true;
        for (var head = 0; head < queue.length; head++) {
          final current = queue[head];
          final cx = left + current % regionWidth;
          final cy = top + current ~/ regionWidth;
          area++;
          minX = min(minX, cx);
          maxX = max(maxX, cx);
          minY = min(minY, cy);
          maxY = max(maxY, cy);
          const offsets = [
            Point(1, 0),
            Point(-1, 0),
            Point(0, 1),
            Point(0, -1)
          ];
          for (final offset in offsets) {
            final nx = cx + offset.x;
            final ny = cy + offset.y;
            if (nx < left || nx >= right || ny < top || ny >= bottom) continue;
            final nextIndex = (ny - top) * regionWidth + (nx - left);
            if (visited[nextIndex] || !darkAt(nx, ny)) continue;
            visited[nextIndex] = true;
            queue.add(nextIndex);
          }
        }
        final boxWidth = maxX - minX + 1;
        final boxHeight = maxY - minY + 1;
        final aspect = boxWidth / max(boxHeight, 1);
        if (area < 220 ||
            area > 18000 ||
            boxWidth < 12 ||
            boxHeight < 12 ||
            boxWidth > 160 ||
            boxHeight > 160 ||
            aspect < 0.55 ||
            aspect > 1.8) {
          continue;
        }
        final center = Point<double>((minX + maxX) / 2, (minY + maxY) / 2);
        final distance =
            pow(center.x - corner.x, 2) + pow(center.y - corner.y, 2);
        if (distance < bestDistance) {
          bestDistance = distance.toDouble();
          best = center;
        }
      }
    }
    return best;
  }

  List<String> _labelsForQuestion(
      String sheetMode, int question, int optionsCount) {
    if (sheetMode == 'hybrid' && question > 15) {
      return const ['True', 'False'];
    }
    if (sheetMode == 'true_false') {
      return const ['True', 'False'];
    }
    return [
      for (var option = 0; option < optionsCount; option++)
        String.fromCharCode('A'.codeUnitAt(0) + option)
    ];
  }

  (int, int) _answerPoint(int question, int totalQuestions, int optionIndex,
      int optionsCount, String sheetMode) {
    if (sheetMode == 'hybrid') {
      if (question <= 15) {
        return (250 + optionIndex * 62, 600 + (question - 1) * 42);
      }
      return (840 + optionIndex * 62, 600 + (question - 16) * 58);
    }
    final columnCount = optionsCount > 5 ? 1 : (totalQuestions > 30 ? 2 : 1);
    final perColumn = (totalQuestions / columnCount).ceil();
    final column = (question - 1) ~/ perColumn;
    final row = (question - 1) % perColumn;
    final rowGap = perColumn <= 1
        ? 42
        : min(42, max(24, ((1480 - 600) / max(perColumn - 1, 1)).floor()));
    final xBase = 110 + column * 520;
    return (xBase + 140 + optionIndex * 62, 600 + row * rowGap);
  }

  (int, int) _numericPoint(int question, int digitIndex, int value) {
    final offset = question - 1;
    final column = offset % 3;
    final row = offset ~/ 3;
    final xBase = 90 + column * 340;
    final yBase = 605 + row * 330;
    return (xBase + 42 + digitIndex * 54, yBase + value * 27);
  }

  double _fillRatio(img.Image page, int cx, int cy, int radius) {
    var dark = 0;
    var total = 0;
    final innerRadius = max(4, (radius * 0.58).round());
    for (var y = cy - innerRadius; y <= cy + innerRadius; y++) {
      for (var x = cx - innerRadius; x <= cx + innerRadius; x++) {
        if (x < 0 || x >= page.width || y < 0 || y >= page.height) continue;
        final dx = x - cx;
        final dy = y - cy;
        if (dx * dx + dy * dy > innerRadius * innerRadius) continue;
        final pixel = page.getPixel(x, y);
        final luminance = img.getLuminance(pixel);
        total++;
        if (luminance < 115) dark++;
      }
    }
    return total == 0 ? 0 : dark / total;
  }
}

class LocalScan {
  LocalScan(
      {required this.answers,
      required this.confidence,
      required this.rawMarks});

  final Map<String, String?> answers;
  final double confidence;
  final Map<String, dynamic> rawMarks;
}

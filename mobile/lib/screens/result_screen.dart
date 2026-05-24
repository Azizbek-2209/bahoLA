import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  static const route = '/result';

  @override
  Widget build(BuildContext context) {
    final result = ModalRoute.of(context)!.settings.arguments as ScanResult;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Instant Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text('${result.percentage.toStringAsFixed(1)}%',
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('${result.score.toStringAsFixed(0)} / ${result.total}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                      'Correct ${result.correctAnswers} out of ${result.total}',
                      style: Theme.of(context).textTheme.titleMedium),
                  if (result.offline) ...[
                    const SizedBox(height: 8),
                    Chip(
                        label: const Text('Saved offline'),
                        avatar: Icon(Icons.offline_pin_outlined,
                            color: scheme.primary)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _MiniStat(
                      label: 'Correct',
                      value: '${result.correctAnswers}',
                      color: Colors.green)),
              const SizedBox(width: 8),
              Expanded(
                  child: _MiniStat(
                      label: 'Wrong',
                      value: '${result.wrongAnswers}',
                      color: Colors.red)),
              const SizedBox(width: 8),
              Expanded(
                  child: _MiniStat(
                      label: 'Skipped',
                      value: '${result.skippedAnswers}',
                      color: Colors.orange)),
            ],
          ),
          const SizedBox(height: 18),
          Text('Topic Analysis',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final entry in result.topicAnalysis.entries)
            Card(
              child: ListTile(
                title: Text(entry.key),
                subtitle: Text(
                    'Correct ${entry.value['correct']} of ${entry.value['total']}'),
                trailing: Text(
                    '${(((entry.value['accuracy'] as num?)?.toDouble() ?? 0) * 100).toStringAsFixed(0)}%'),
              ),
            ),
          const SizedBox(height: 18),
          Text('Answer Check', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _AnswerBubbleGrid(answers: _sortedAnswers(result.answers)),
          const SizedBox(height: 8),
          for (final entry in _sortedAnswers(result.answers))
            _AnswerRow(
                question: entry.key,
                data: Map<String, dynamic>.from(entry.value as Map)),
          const SizedBox(height: 18),
          Text('Connected Platforms',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const _PublishButtons(),
          const SizedBox(height: 18),
          Text('AI Recommendations',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final item in result.aiRecommendations)
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text(item),
              ),
            ),
        ],
      ),
    );
  }

  List<MapEntry<String, dynamic>> _sortedAnswers(Map<String, dynamic> answers) {
    final entries = answers.entries.toList();
    entries.sort((a, b) =>
        (int.tryParse(a.key) ?? 0).compareTo(int.tryParse(b.key) ?? 0));
    return entries;
  }
}

class _AnswerBubbleGrid extends StatelessWidget {
  const _AnswerBubbleGrid({required this.answers});

  final List<MapEntry<String, dynamic>> answers;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final entry in answers) _buildRow(entry),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(MapEntry<String, dynamic> entry) {
    final data = Map<String, dynamic>.from(entry.value as Map);
    final labels = _labelsFor(data);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 32, child: Text(entry.key)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final label in labels)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _ChoiceBubble(label: label, data: data),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> get _mcqLabels => const ['A', 'B', 'C', 'D', 'E'];

  List<String> _labelsFor(Map<String, dynamic> data) {
    final expected = data['expected']?.toString();
    final selected = data['selected']?.toString();
    final isTrueFalse = expected == 'True' ||
        expected == 'False' ||
        selected == 'True' ||
        selected == 'False';
    return isTrueFalse ? const ['True', 'False'] : _mcqLabels;
  }
}

class _ChoiceBubble extends StatelessWidget {
  const _ChoiceBubble({required this.label, required this.data});

  final String label;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final selected = data['selected']?.toString();
    final expected = data['expected']?.toString();
    final isSkipped = data['is_skipped'] == true;
    final isSelected = selected?.split(',').contains(label) ?? false;
    final isExpected = expected == label;
    Color background = Colors.grey.shade300;
    Color foreground = Colors.black87;
    if (isSkipped && isExpected) {
      background = Colors.amber;
    } else if (isSelected && isExpected) {
      background = Colors.green;
      foreground = Colors.white;
    } else if (isSelected && !isExpected) {
      background = Colors.red;
      foreground = Colors.white;
    } else if (isExpected) {
      background = Colors.green.withValues(alpha: .18);
    }
    return Container(
      width: label.length > 1 ? 82 : 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(18)),
      child: Text(label,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700)),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(
      {required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({required this.question, required this.data});

  final String question;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final isSkipped = data['is_skipped'] == true;
    final isMultiMarked = data['is_multi_marked'] == true;
    final isCorrect = data['is_correct'] == true;
    final status = isSkipped
        ? 'Skipped'
        : isMultiMarked
            ? 'Multi'
            : isCorrect
                ? 'Correct'
                : 'Wrong';
    final color = isSkipped
        ? Colors.amber
        : isMultiMarked
            ? Colors.deepOrange
            : isCorrect
                ? Colors.green
                : Colors.red;
    final selected = data['selected']?.toString() ?? '-';
    final expected = data['expected']?.toString() ?? '-';
    return Card(
      child: ListTile(
        dense: true,
        leading: CircleAvatar(radius: 18, child: Text(question)),
        title: Text('Selected $selected | Key $expected'),
        subtitle: Text(data['topic']?.toString() ?? 'Unmapped'),
        trailing: Chip(
          label: Text(status),
          side: BorderSide(color: color.withValues(alpha: .35)),
          backgroundColor: color.withValues(alpha: .10),
        ),
      ),
    );
  }
}

class _PublishButtons extends StatelessWidget {
  const _PublishButtons();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _publish(context, 'hemis'),
          icon: const Icon(Icons.cloud_upload_outlined),
          label: const Text('HEMIS'),
        ),
        OutlinedButton.icon(
          onPressed: () => _publish(context, 'kundalik'),
          icon: const Icon(Icons.cloud_upload_outlined),
          label: const Text('Kundalik.com'),
        ),
      ],
    );
  }

  Future<void> _publish(BuildContext context, String platform) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await context
          .read<AppSession>()
          .api
          .publishResults(platform: platform);
      messenger.showSnackBar(SnackBar(
          content: Text(response['message']?.toString() ??
              'Publish ${response['status']}')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

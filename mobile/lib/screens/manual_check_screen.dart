import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../services/result_evaluator.dart';
import 'result_screen.dart';

class ManualCheckScreen extends StatefulWidget {
  const ManualCheckScreen({super.key});

  static const route = '/manual-check';

  @override
  State<ManualCheckScreen> createState() => _ManualCheckScreenState();
}

class _ManualCheckScreenState extends State<ManualCheckScreen> {
  final Map<String, String?> _answers = {};
  bool _checking = false;

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)?.settings.arguments as Exam?;
    if (exam == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Check Answers')),
        body: const Center(child: Text('Choose an exam first.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Check Answers')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title:
                Text(exam.title, style: Theme.of(context).textTheme.titleLarge),
            subtitle: Text(
                '${exam.totalQuestions} questions | ${exam.optionsCount} answer options'),
          ),
          const SizedBox(height: 8),
          for (var i = 1; i <= exam.totalQuestions; i++)
            _QuestionAnswerPicker(
              questionNumber: i,
              exam: exam,
              labels: _labelsForQuestion(exam, i),
              selected: _answers['$i'],
              onChanged: (value) => setState(() => _answers['$i'] = value),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _checking ? null : () => setState(_answers.clear),
                  icon: const Icon(Icons.refresh_outlined),
                  label: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _checking ? null : () => _check(exam),
                  icon: _checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.fact_check_outlined),
                  label: const Text('Check Score'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _check(Exam exam) async {
    setState(() => _checking = true);
    final session = context.read<AppSession>();
    final messenger = ScaffoldMessenger.of(context);
    final detectedAnswers = {
      for (var i = 1; i <= exam.totalQuestions; i++)
        '$i': _normalized(_answers['$i']),
    };
    ScanResult result;
    var checkedLocally = false;
    try {
      result = await session.api.checkAnswers(
        examId: exam.id,
        detectedAnswers: detectedAnswers,
        deviceId: session.deviceId,
      );
    } catch (_) {
      checkedLocally = true;
      result = evaluateLocalAnswers(
        exam,
        detectedAnswers,
        recommendationFallback:
            'Server was unavailable, so this score was checked on the device.',
      );
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (checkedLocally) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Checked locally because the server is unavailable.')));
    }
    Navigator.of(context).pushNamed(ResultScreen.route, arguments: result);
  }

  String? _normalized(String? value) {
    final raw = value?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.toLowerCase() == 'true') return 'True';
    if (raw.toLowerCase() == 'false') return 'False';
    return raw.toUpperCase();
  }

  List<String> _labelsForQuestion(Exam exam, int question) {
    if (exam.sheetMode == 'hybrid' && question > 15) {
      return const ['True', 'False'];
    }
    if (exam.sheetMode == 'true_false') {
      return const ['True', 'False'];
    }
    return [
      for (var i = 0; i < exam.optionsCount.clamp(1, 5); i++)
        String.fromCharCode('A'.codeUnitAt(0) + i)
    ];
  }
}

class _QuestionAnswerPicker extends StatelessWidget {
  const _QuestionAnswerPicker({
    required this.questionNumber,
    required this.exam,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final int questionNumber;
  final Exam exam;
  final List<String> labels;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final question = questionNumber - 1 < exam.questions.length
        ? exam.questions[questionNumber - 1]
        : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Q$questionNumber',
                style: Theme.of(context).textTheme.titleSmall),
            if (question != null) ...[
              const SizedBox(height: 4),
              Text(question.text, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 10),
            if (exam.sheetMode == 'numeric')
              TextFormField(
                initialValue: selected ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Student answer'),
                onChanged: onChanged,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<String>(
                        emptySelectionAllowed: true,
                        showSelectedIcon: false,
                        segments: [
                          for (final label in labels)
                            ButtonSegment(value: label, label: Text(label)),
                        ],
                        selected: selected == null ? <String>{} : {selected!},
                        onSelectionChanged: (value) =>
                            onChanged(value.isEmpty ? null : value.first),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Skip',
                    onPressed: () => onChanged(null),
                    icon: const Icon(Icons.block_outlined),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

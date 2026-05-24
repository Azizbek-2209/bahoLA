import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class AnswerKeyScreen extends StatefulWidget {
  const AnswerKeyScreen({super.key});

  static const route = '/answer-key';

  @override
  State<AnswerKeyScreen> createState() => _AnswerKeyScreenState();
}

class _AnswerKeyScreenState extends State<AnswerKeyScreen> {
  final _key = <String, String>{};
  var _initialized = false;
  var _setName = 'A';
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    if (!_initialized) {
      _key.addAll(exam.answerKey);
      _initialized = true;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Answer Key')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Text('Select Set',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: _setName,
                items: const [
                  DropdownMenuItem(value: 'A', child: Text('A')),
                  DropdownMenuItem(value: 'B', child: Text('B')),
                  DropdownMenuItem(value: 'C', child: Text('C')),
                  DropdownMenuItem(value: 'D', child: Text('D')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _setName = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 1; i <= exam.totalQuestions; i++)
            _KeyRow(
              number: i,
              labels: _labelsForQuestion(exam, i),
              selected: _key['$i'],
              onChanged: (value) => setState(() => _key['$i'] = value),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => setState(_key.clear),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : () => _save(exam),
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save(Exam exam) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AppSession>().api.updateAnswerKey(exam.id, _key);
      messenger.showSnackBar(const SnackBar(content: Text('Answer key saved')));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<String> _labelsForQuestion(Exam exam, int question) {
    if (exam.sheetMode == 'hybrid' && question > 15) {
      return const ['True', 'False'];
    }
    if (exam.sheetMode == 'true_false') {
      return const ['True', 'False'];
    }
    return const ['A', 'B', 'C', 'D', 'E'];
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.number,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final int number;
  final List<String> labels;
  final String? selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
                width: 34,
                child: Text('$number',
                    style: Theme.of(context).textTheme.titleMedium)),
            for (final label in labels)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => onChanged(label),
                  child: Container(
                    width: label.length > 1 ? 116 : 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected == label
                          ? Colors.green
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color:
                            selected == label ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

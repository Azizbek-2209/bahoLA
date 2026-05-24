import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class ExamSettingsScreen extends StatefulWidget {
  const ExamSettingsScreen({super.key});

  static const route = '/exam-settings';

  @override
  State<ExamSettingsScreen> createState() => _ExamSettingsScreenState();
}

class _ExamSettingsScreenState extends State<ExamSettingsScreen> {
  final _title = TextEditingController();
  var _duration = 45.0;
  var _difficulty = 'mixed';
  var _status = 'ready';
  var _initialized = false;
  var _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    if (!_initialized) {
      _title.text = exam.title;
      _duration = exam.durationMinutes.toDouble();
      _difficulty = exam.difficulty;
      _status = exam.status;
      _initialized = true;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Exam Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Exam title'),
          ),
          const SizedBox(height: 16),
          Text('${_duration.round()} minutes',
              style: Theme.of(context).textTheme.labelLarge),
          Slider(
            value: _duration,
            min: 10,
            max: 180,
            divisions: 17,
            label: '${_duration.round()}',
            onChanged: (value) => setState(() => _duration = value),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'easy', label: Text('Easy')),
              ButtonSegment(value: 'mixed', label: Text('Mixed')),
              ButtonSegment(value: 'hard', label: Text('Hard')),
            ],
            selected: {_difficulty},
            onSelectionChanged: (value) =>
                setState(() => _difficulty = value.first),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: _status == 'ready',
            onChanged: (value) =>
                setState(() => _status = value ? 'ready' : 'draft'),
            title: const Text('Ready for scanning'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving ? null : () => _save(exam),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
            label: const Text('Save settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(Exam exam) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AppSession>().api.updateExamSettings(
            exam.id,
            title: _title.text.trim().isEmpty ? exam.title : _title.text.trim(),
            durationMinutes: _duration.round(),
            difficulty: _difficulty,
            status: _status,
          );
      messenger.showSnackBar(const SnackBar(content: Text('Settings saved')));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

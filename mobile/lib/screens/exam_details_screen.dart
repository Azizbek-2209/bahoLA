import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';
import 'absentees_screen.dart';
import 'answer_key_screen.dart';
import 'exam_reports_screen.dart';
import 'exam_settings_screen.dart';
import 'item_analytics_screen.dart';
import 'scanner_screen.dart';
import 'share_reports_screen.dart';

class ExamDetailsScreen extends StatelessWidget {
  const ExamDetailsScreen({super.key});

  static const route = '/exam-details';

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Details'),
        actions: [
          IconButton(
            tooltip: 'Share',
            onPressed: () => Navigator.of(context)
                .pushNamed(ShareReportsScreen.route, arguments: exam),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exam.title,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      _Meta(
                          icon: Icons.quiz_outlined,
                          label: '${exam.totalQuestions}'),
                      _Meta(
                          icon: Icons.key_outlined,
                          label: '${exam.optionsCount} options'),
                      _Meta(icon: Icons.groups_outlined, label: exam.subject),
                      _Meta(icon: Icons.lock_outline, label: 'Private'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.of(context)
                        .pushNamed(ScannerScreen.route, arguments: exam),
                    child: const Text('Start scanning'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text('Exam Management',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _ActionGrid(actions: [
            _ExamAction(
                'Answer Key',
                Icons.key_outlined,
                () => Navigator.of(context)
                    .pushNamed(AnswerKeyScreen.route, arguments: exam)),
            _ExamAction(
                'Scan Sheet',
                Icons.document_scanner_outlined,
                () => Navigator.of(context)
                    .pushNamed(ScannerScreen.route, arguments: exam)),
            _ExamAction(
                'Exam Settings',
                Icons.settings_outlined,
                () => Navigator.of(context)
                    .pushNamed(ExamSettingsScreen.route, arguments: exam)),
            _ExamAction('OMR/Bubble Sheet', Icons.ballot_outlined,
                () => _open(context, exam, 'omr')),
          ]),
          const SizedBox(height: 22),
          Text('Reporting', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _ActionGrid(actions: [
            _ExamAction(
                'View Reports',
                Icons.file_copy_outlined,
                () => Navigator.of(context)
                    .pushNamed(ExamReportsScreen.route, arguments: exam)),
            _ExamAction('Download Excel', Icons.table_chart_outlined,
                () => _open(context, exam, 'excel')),
            _ExamAction(
                'Analysis',
                Icons.analytics_outlined,
                () => Navigator.of(context)
                    .pushNamed(ItemAnalyticsScreen.route, arguments: exam)),
            _ExamAction(
                'Publish',
                Icons.upload_outlined,
                () => Navigator.of(context)
                    .pushNamed(ShareReportsScreen.route, arguments: exam)),
            _ExamAction(
                'Absentees',
                Icons.person_remove_outlined,
                () => Navigator.of(context)
                    .pushNamed(AbsenteesScreen.route, arguments: exam)),
          ]),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Exam exam, String type) async {
    final api = context.read<AppSession>().api;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final uri = type == 'excel'
          ? api.excelReportUrl(exam.id)
          : api.omrSheetUrl(exam.id);
      final filename = type == 'excel'
          ? 'exam_${exam.id}_results.xlsx'
          : 'exam_${exam.id}_omr_sheet.pdf';
      final file = await api.downloadFile(uri, filename);
      await OpenFilex.open(file.path);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _ExamAction {
  const _ExamAction(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions});

  final List<_ExamAction> actions;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      childAspectRatio: .92,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final action in actions)
          InkWell(
            onTap: action.onTap,
            borderRadius: BorderRadius.circular(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: .08),
                  child: Icon(action.icon),
                ),
                const SizedBox(height: 8),
                Text(action.label, textAlign: TextAlign.center),
              ],
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../widgets/app_shell.dart';
import 'answer_key_screen.dart';
import 'exam_builder_screen.dart';
import 'exam_details_screen.dart';
import 'exam_reports_screen.dart';
import 'item_analytics_screen.dart';
import 'manual_check_screen.dart';
import 'share_reports_screen.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key, this.embed = false});

  static const route = '/exams';
  final bool embed;

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  late Future<List<Exam>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AppSession>().api.exams();
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<Exam>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final exams = snapshot.data!;
        return RefreshIndicator(
          onRefresh: () async {
            setState(() => _future = context.read<AppSession>().api.exams());
            await _future;
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: () async {
                  await Navigator.of(context)
                      .pushNamed(ExamBuilderScreen.route);
                  if (mounted) {
                    setState(
                        () => _future = context.read<AppSession>().api.exams());
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Create AI Exam'),
              ),
              const SizedBox(height: 14),
              for (final exam in exams) _ExamTile(exam: exam),
            ],
          ),
        );
      },
    );
    if (widget.embed) return body;
    return AppShell(title: 'Exams', child: body);
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AppSession>().api;
    final session = context.watch<AppSession>();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const Icon(Icons.assignment_outlined),
        title: Text(exam.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${exam.subject} | ${exam.topic} | ${exam.totalQuestions} questions'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(ExamDetailsScreen.route, arguments: exam),
                icon: const Icon(Icons.manage_search_outlined),
                label: const Text('Details'),
              ),
              OutlinedButton.icon(
                onPressed: () => _download(
                    context,
                    api.omrSheetUrl(exam.id, language: session.sheetLanguage),
                    'exam_${exam.id}_omr_sheet.pdf'),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('OMR Sheet'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(AnswerKeyScreen.route, arguments: exam),
                icon: const Icon(Icons.edit_note_outlined),
                label: const Text('Answer Key'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(ManualCheckScreen.route, arguments: exam),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Check Answers'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(ItemAnalyticsScreen.route, arguments: exam),
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Item Analysis'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(ExamReportsScreen.route, arguments: exam),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Reports'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(ShareReportsScreen.route, arguments: exam),
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Share'),
              ),
              OutlinedButton.icon(
                onPressed: () => _download(context, api.pdfReportUrl(exam.id),
                    'exam_${exam.id}_report.pdf'),
                icon: const Icon(Icons.summarize_outlined),
                label: const Text('PDF'),
              ),
              OutlinedButton.icon(
                onPressed: () => _download(context, api.excelReportUrl(exam.id),
                    'exam_${exam.id}_results.xlsx'),
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Excel'),
              ),
              OutlinedButton.icon(
                onPressed: () => _download(context, api.csvReportUrl(exam.id),
                    'exam_${exam.id}_results.csv'),
                icon: const Icon(Icons.grid_on_outlined),
                label: const Text('CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _download(BuildContext context, Uri uri, String filename) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file =
          await context.read<AppSession>().api.downloadFile(uri, filename);
      final result = await OpenFilex.open(file.path);
      if (result.type == ResultType.done) {
        messenger.showSnackBar(SnackBar(content: Text('Opened $filename')));
      } else {
        messenger.showSnackBar(SnackBar(
            content: Text(
                'Saved ${file.path}. Install a PDF/Excel viewer if it does not open.')));
      }
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

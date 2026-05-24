import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class ExamReportsScreen extends StatelessWidget {
  const ExamReportsScreen({super.key});

  static const route = '/exam-reports';

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    final future = context.read<AppSession>().api.examReports(exam.id);
    return Scaffold(
      appBar: AppBar(title: Text(exam.title)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reports =
              (snapshot.data!['reports'] as List? ?? []).cast<Map>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                      child: _Summary(
                          label: 'Marks',
                          value: '${snapshot.data!['total_marks']}')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _Summary(
                          label: 'Reports', value: '${reports.length}')),
                ],
              ),
              const SizedBox(height: 12),
              for (final report in reports) _ReportTile(report: report),
            ],
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.functions_outlined),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label),
                Text(value, style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});

  final Map report;

  @override
  Widget build(BuildContext context) {
    final name = report['name'].toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                    child: Text(name.isEmpty ? '?' : name[0].toUpperCase())),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(report['roll_number'].toString()),
                    ],
                  ),
                ),
                Chip(label: Text('${report['percentage']}%')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Count(icon: Icons.functions, value: '${report['score']}'),
                _Count(
                    icon: Icons.check_circle_outline,
                    value: '${report['correct']}',
                    color: Colors.green),
                _Count(
                    icon: Icons.cancel_outlined,
                    value: '${report['wrong']}',
                    color: Colors.red),
                _Count(
                    icon: Icons.radio_button_unchecked,
                    value: '${report['skipped']}',
                    color: Colors.amber),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.value, this.color});

  final IconData icon;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 4),
          Text(value,
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

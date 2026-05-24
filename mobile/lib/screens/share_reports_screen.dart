import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class ShareReportsScreen extends StatelessWidget {
  const ShareReportsScreen({super.key});

  static const route = '/share-reports';

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)?.settings.arguments as Exam?;
    final future = exam == null
        ? null
        : context.read<AppSession>().api.shareLinks(exam.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Share Reports')),
      body: future == null
          ? const Center(child: Text('Open sharing from an exam.'))
          : FutureBuilder<Map<String, dynamic>>(
              future: future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final links = snapshot.data!;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(exam!.title,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    _ShareTile(
                        label: 'Student/Parent portal',
                        url: links['student_portal'] as String),
                    _ShareTile(
                        label: 'PDF report', url: links['pdf'] as String),
                    _ShareTile(
                        label: 'Excel data', url: links['excel'] as String),
                    _ShareTile(label: 'CSV data', url: links['csv'] as String),
                    const SizedBox(height: 12),
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.email_outlined),
                        title: Text('Email publishing'),
                        subtitle: Text(
                            'Ready for SMTP or parent portal connector configuration.'),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _ShareTile extends StatelessWidget {
  const _ShareTile({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.link_outlined),
        title: Text(label),
        subtitle: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.open_in_new),
        onTap: () =>
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      ),
    );
  }
}

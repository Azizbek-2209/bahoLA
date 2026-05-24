import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class ItemAnalyticsScreen extends StatelessWidget {
  const ItemAnalyticsScreen({super.key});

  static const route = '/item-analytics';

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    final future = context.read<AppSession>().api.itemAnalytics(exam.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Item Analysis')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = (snapshot.data!['items'] as List? ?? []).cast<Map>();
          if (items.isEmpty) {
            return const Center(
                child: Text('Scan sheets to calculate item analytics.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(exam.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final item in items)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${item['question']}')),
                    title: Text(
                        'Correct ${(100 * (item['correct_rate'] as num)).toStringAsFixed(0)}%'),
                    subtitle: Text(
                        'Discriminant ${item['discriminant_factor']} | Difficulty ${item['difficulty_index']} | Skipped ${(100 * (item['skip_rate'] as num)).toStringAsFixed(0)}%'),
                    trailing: Icon(
                      item['flag'] == 'review'
                          ? Icons.warning_amber_outlined
                          : Icons.check_circle_outline,
                      color: item['flag'] == 'review'
                          ? Colors.orange
                          : Colors.green,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../services/auth_service.dart';

class AbsenteesScreen extends StatelessWidget {
  const AbsenteesScreen({super.key});

  static const route = '/absentees';

  @override
  Widget build(BuildContext context) {
    final exam = ModalRoute.of(context)!.settings.arguments as Exam;
    final future = context.read<AppSession>().api.examAbsentees(exam.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Absentees')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final absentees =
              (snapshot.data!['absentees'] as List? ?? []).cast<Map>();
          if (absentees.isEmpty) {
            return const Center(child: Text('No absentees'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${absentees.length} missing sheets',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              for (final student in absentees)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_remove_outlined),
                    title: Text(student['name'].toString()),
                    subtitle: Text(
                        'Roll ${student['roll_number']} | ${student['reason']}'),
                    trailing: OutlinedButton(
                      onPressed: () =>
                          ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'Reminder prepared for ${student['name']}')),
                      ),
                      child: const Text('Remind'),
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

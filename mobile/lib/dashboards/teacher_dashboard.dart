import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../analytics/analytics_widgets.dart';
import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/metric_card.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key, this.embed = false});

  static const route = '/teacher-dashboard';
  final bool embed;

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  late Future<AnalyticsSummary> _future;
  late Future<List<ClassGroup>> _classesFuture;
  int? _classId;

  @override
  void initState() {
    super.initState();
    _classesFuture = context.read<AppSession>().api.classes();
    _future =
        context.read<AppSession>().api.teacherAnalytics(classId: _classId);
  }

  @override
  Widget build(BuildContext context) {
    final body = RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _classesFuture = context.read<AppSession>().api.classes();
          _future = context
              .read<AppSession>()
              .api
              .teacherAnalytics(classId: _classId);
        });
        await _future;
      },
      child: FutureBuilder<AnalyticsSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final summary = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FutureBuilder<List<ClassGroup>>(
                future: _classesFuture,
                builder: (context, classSnapshot) {
                  final classes = classSnapshot.data ?? [];
                  return DropdownButtonFormField<int?>(
                    initialValue: _classId,
                    decoration: const InputDecoration(labelText: 'Class focus'),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('All classes')),
                      for (final item in classes)
                        DropdownMenuItem<int?>(
                            value: item.id,
                            child: Text('${item.name} | Grade ${item.grade}')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _classId = value;
                        _future = context
                            .read<AppSession>()
                            .api
                            .teacherAnalytics(classId: value);
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  MetricCard(
                      label: 'Average',
                      value: '${summary.averageScore.toStringAsFixed(1)}%',
                      icon: Icons.speed_outlined),
                  MetricCard(
                      label: 'Scans',
                      value: '${summary.scanCount}',
                      icon: Icons.document_scanner_outlined),
                  MetricCard(
                      label: 'Weak Topics',
                      value: '${summary.weakTopics.length}',
                      icon: Icons.topic_outlined),
                  MetricCard(
                      label: 'Alerts',
                      value: '${summary.aiAlerts.length}',
                      icon: Icons.notifications_active_outlined),
                ],
              ),
              const SizedBox(height: 18),
              Text('Student Ranking',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final student in summary.studentRankings.take(6))
                Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${student['rank']}')),
                    title: Text(student['name'].toString()),
                    subtitle: Text('${student['scan_count']} scan(s)'),
                    trailing: Text('${student['average']}%'),
                  ),
                ),
              const SizedBox(height: 18),
              Text('Personalized Support',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (summary.strugglingStudents.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('No struggling students yet'),
                  ),
                )
              else
                for (final student in summary.strugglingStudents)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_off_outlined),
                      title: Text(student['name'].toString()),
                      subtitle: Text(student['focus']?.toString() ??
                          'Needs ${student['missing_points']} more percentage points'),
                      trailing: Text('${student['average']}%'),
                    ),
                  ),
              const SizedBox(height: 18),
              Text('Weak Topics',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: TopicAccuracyChart(topics: summary.weakTopics),
                ),
              ),
              const SizedBox(height: 18),
              Text('AI Alerts', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              AlertList(alerts: summary.aiAlerts),
            ],
          );
        },
      ),
    );
    if (widget.embed) return body;
    return AppShell(title: 'Teacher Dashboard', child: body);
  }
}

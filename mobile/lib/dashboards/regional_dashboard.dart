import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/metric_card.dart';

class RegionalDashboard extends StatefulWidget {
  const RegionalDashboard({super.key, this.embed = false});

  static const route = '/regional-dashboard';
  final bool embed;

  @override
  State<RegionalDashboard> createState() => _RegionalDashboardState();
}

class _RegionalDashboardState extends State<RegionalDashboard> {
  late Future<Map<String, dynamic>> _future;
  var _subject = 'Mathematics';
  static const _subjects = [
    'Mathematics',
    'Science',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
    'Computer Science',
  ];

  @override
  void initState() {
    super.initState();
    _future =
        context.read<AppSession>().api.regionalAnalytics(subject: _subject);
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final schools = (data['school_leaderboard'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        final regions = (data['region_leaderboard'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        final heatmap = (snapshot.data!['weakness_heatmap'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        final leadingRegion =
            Map<String, dynamic>.from(data['leading_region'] as Map);
        final leadingSchool =
            Map<String, dynamic>.from(data['leading_school'] as Map);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _subject,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [
                for (final subject in _subjects)
                  DropdownMenuItem(value: subject, child: Text(subject)),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _subject = value;
                  _future = context
                      .read<AppSession>()
                      .api
                      .regionalAnalytics(subject: value);
                });
              },
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_graph_outlined),
                title: Text('${data['subject']} pulse'),
                subtitle: Text(data['trend']?.toString() ??
                    'Subject performance is being monitored'),
                trailing: const Icon(Icons.bolt_outlined),
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                MetricCard(
                    label: 'Leading Region',
                    value: leadingRegion['region'].toString(),
                    icon: Icons.workspace_premium_outlined),
                MetricCard(
                    label: 'Leading School',
                    value: '${leadingSchool['average']}%',
                    icon: Icons.school_outlined),
              ],
            ),
            const SizedBox(height: 18),
            Text('Uzbekistan Region Ranking',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final region in regions)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${region['rank']}')),
                  title: Text(region['region'].toString()),
                  subtitle: Text(
                      '${region['scan_count']} scans | ${region['school_count']} schools | +${region['momentum']}%'),
                  trailing: Text('${region['average']}%'),
                ),
              ),
            const SizedBox(height: 18),
            Text('School Leaders in $_subject',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final school in schools)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${school['rank']}')),
                  title: Text(school['school'].toString()),
                  subtitle: Text(
                      '${school['region']} | ${school['scan_count']} scans | +${school['growth']}%'),
                  trailing: Text('${school['average']}%'),
                ),
              ),
            const SizedBox(height: 18),
            Text('Regional Risk Heatmap',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in heatmap)
                  Container(
                    width: 86,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Color.lerp(Colors.green, Colors.red,
                          (item['risk'] as num).toDouble()),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item['label']}\n${item['average']}%',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
    if (widget.embed) return body;
    return AppShell(title: 'Regional Analytics', child: body);
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class TopicAccuracyChart extends StatelessWidget {
  const TopicAccuracyChart({super.key, required this.topics});

  final List<Map<String, dynamic>> topics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bars = topics.take(6).toList();
    if (bars.isEmpty) {
      return const SizedBox(
          height: 180, child: Center(child: Text('No topic data yet')));
    }
    return SizedBox(
      height: 210,
      child: BarChart(
        BarChartData(
          maxY: 1,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(drawVerticalLine: false),
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= bars.length) {
                    return const SizedBox.shrink();
                  }
                  final label = (bars[index]['topic'] ?? 'Topic').toString();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        label.length > 9 ? '${label.substring(0, 9)}.' : label,
                        style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: (bars[i]['accuracy'] as num?)?.toDouble() ?? 0,
                    width: 18,
                    borderRadius: BorderRadius.circular(4),
                    color: scheme.primary,
                    backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: 1,
                        color: scheme.surfaceContainerHighest),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AlertList extends StatelessWidget {
  const AlertList({super.key, required this.alerts});

  final List<String> alerts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final alert in alerts)
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text(alert),
              dense: true,
            ),
          ),
      ],
    );
  }
}

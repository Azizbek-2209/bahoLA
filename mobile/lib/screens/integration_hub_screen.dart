import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/app_shell.dart';

class IntegrationHubScreen extends StatelessWidget {
  const IntegrationHubScreen({super.key, this.embed = false});

  static const route = '/integrations';
  final bool embed;

  @override
  Widget build(BuildContext context) {
    final future = context.read<AppSession>().api.integrations();
    final body = FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final connectors = (snapshot.data!['connectors'] as List).cast<Map>();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final connector in connectors)
              _ConnectorTile(connector: connector),
          ],
        );
      },
    );
    if (embed) return body;
    return AppShell(title: 'Integration Hub', child: body);
  }
}

class _ConnectorTile extends StatelessWidget {
  const _ConnectorTile({required this.connector});

  final Map connector;

  @override
  Widget build(BuildContext context) {
    final status = connector['status'].toString();
    final id = connector['id'].toString();
    return Card(
      child: ListTile(
        leading: Icon(status == 'available' || status == 'demo_ready'
            ? Icons.hub_outlined
            : Icons.lock_outline),
        title: Text(connector['name'] as String),
        subtitle: Text('${connector['direction']} | $status'),
        trailing: OutlinedButton(
          onPressed: () => _publish(context, id),
          child: Text(id == 'csv' ? 'Open' : 'Use'),
        ),
      ),
    );
  }

  Future<void> _publish(BuildContext context, String platform) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await context
          .read<AppSession>()
          .api
          .publishResults(platform: platform);
      messenger.showSnackBar(SnackBar(
          content: Text(response['message']?.toString() ??
              'Publish ${response['status']}')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

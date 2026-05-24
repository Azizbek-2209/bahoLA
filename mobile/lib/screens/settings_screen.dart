import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/app_shell.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.embed = false});

  static const route = '/settings';
  final bool embed;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    final body = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.language_outlined),
            title: const Text('Answer sheet language'),
            subtitle: const Text('Used when exporting OMR sheets'),
            trailing: DropdownButton<String>(
              value: session.sheetLanguage,
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'uz', child: Text('Uzbek')),
                DropdownMenuItem(value: 'ru', child: Text('Russian')),
              ],
              onChanged: (value) {
                if (value != null) session.setSheetLanguage(value);
              },
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.devices_outlined),
            title: const Text('Scanner device ID'),
            subtitle: Text(session.deviceId),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Multi-device sync queue'),
            subtitle: Text('${session.pendingScans} offline scans waiting'),
            trailing: FilledButton(
                onPressed: session.syncOfflineScans, child: const Text('Sync')),
          ),
        ),
      ],
    );
    if (embed) return body;
    return AppShell(title: 'Settings', child: body);
  }
}

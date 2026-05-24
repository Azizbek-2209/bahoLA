import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

class AppShell extends StatelessWidget {
  const AppShell(
      {super.key, required this.title, required this.child, this.actions});

  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Sync',
            onPressed:
                session.syncing ? null : () => session.syncOfflineScans(),
            icon: session.syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Badge(
                    isLabelVisible: session.pendingScans > 0,
                    label: Text('${session.pendingScans}'),
                    child: const Icon(Icons.sync),
                  ),
          ),
          IconButton(
            tooltip: 'Theme',
            onPressed: session.toggleTheme,
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) async {
              if (value == 'logout') {
                await session.logout();
                if (context.mounted) {
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil('/login', (_) => false);
                }
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
          ),
          ...?actions,
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

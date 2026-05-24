import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dashboards/regional_dashboard.dart';
import '../dashboards/teacher_dashboard.dart';
import '../services/auth_service.dart';
import 'exams_screen.dart';
import 'classes_screen.dart';
import 'integration_hub_screen.dart';
import 'login_screen.dart';
import 'scanner_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const route = '/';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _index = 0;

  static const _titles = [
    'Teacher Dashboard',
    'Classes',
    'Exams',
    'Scan Sheet',
    'Regional Analytics',
    'Integration Hub',
    'Settings',
  ];

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSession>();
    final pages = const [
      TeacherDashboard(embed: true),
      ClassesScreen(embed: true),
      ExamsScreen(embed: true),
      ScannerScreen(embed: true),
      RegionalDashboard(embed: true),
      IntegrationHubScreen(embed: true),
      SettingsScreen(embed: true),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: pages[_index],
      drawer: NavigationDrawer(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          Navigator.of(context).pop();
          setState(() => _index = value);
        },
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(session.user?.fullName ?? 'Teacher',
                style: Theme.of(context).textTheme.titleMedium),
          ),
          const NavigationDrawerDestination(
              icon: Icon(Icons.dashboard_outlined), label: Text('Dashboard')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.groups_outlined), label: Text('Classes')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.assignment_outlined), label: Text('Exams')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.document_scanner_outlined), label: Text('Scan')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.map_outlined), label: Text('Regional')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.hub_outlined), label: Text('Integrations')),
          const NavigationDrawerDestination(
              icon: Icon(Icons.settings_outlined), label: Text('Settings')),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () async {
              await session.logout();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed(LoginScreen.route);
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index < 4 ? _index : 0,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Classes'),
          NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment),
              label: 'Exams'),
          NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              selectedIcon: Icon(Icons.document_scanner),
              label: 'Scan'),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'brand.dart';
import 'dashboards/regional_dashboard.dart';
import 'dashboards/teacher_dashboard.dart';
import 'screens/absentees_screen.dart';
import 'screens/answer_key_screen.dart';
import 'screens/exam_builder_screen.dart';
import 'screens/exam_details_screen.dart';
import 'screens/exam_reports_screen.dart';
import 'screens/exam_settings_screen.dart';
import 'screens/classes_screen.dart';
import 'screens/exams_screen.dart';
import 'screens/home_screen.dart';
import 'screens/integration_hub_screen.dart';
import 'screens/item_analytics_screen.dart';
import 'screens/login_screen.dart';
import 'screens/manual_check_screen.dart';
import 'screens/result_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/share_reports_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/offline_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();
  final offlineStore = OfflineStore();
  await offlineStore.init();
  final session = AppSession(api: api, offlineStore: offlineStore);
  await session.restore();
  runApp(BahoLaApp(session: session));
}

class BahoLaApp extends StatelessWidget {
  const BahoLaApp({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: session,
      child: Consumer<AppSession>(
        builder: (context, appSession, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: AppBrand.name,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: appSession.themeMode,
            initialRoute:
                appSession.isSignedIn ? HomeScreen.route : LoginScreen.route,
            routes: {
              LoginScreen.route: (_) => const LoginScreen(),
              HomeScreen.route: (_) => const HomeScreen(),
              AbsenteesScreen.route: (_) => const AbsenteesScreen(),
              ClassesScreen.route: (_) => const ClassesScreen(),
              ExamsScreen.route: (_) => const ExamsScreen(),
              ExamBuilderScreen.route: (_) => const ExamBuilderScreen(),
              ExamDetailsScreen.route: (_) => const ExamDetailsScreen(),
              ExamSettingsScreen.route: (_) => const ExamSettingsScreen(),
              AnswerKeyScreen.route: (_) => const AnswerKeyScreen(),
              ExamReportsScreen.route: (_) => const ExamReportsScreen(),
              ItemAnalyticsScreen.route: (_) => const ItemAnalyticsScreen(),
              ShareReportsScreen.route: (_) => const ShareReportsScreen(),
              IntegrationHubScreen.route: (_) => const IntegrationHubScreen(),
              SettingsScreen.route: (_) => const SettingsScreen(),
              ManualCheckScreen.route: (_) => const ManualCheckScreen(),
              ScannerScreen.route: (_) => const ScannerScreen(),
              TeacherDashboard.route: (_) => const TeacherDashboard(),
              RegionalDashboard.route: (_) => const RegionalDashboard(),
              ResultScreen.route: (_) => const ResultScreen(),
            },
          );
        },
      ),
    );
  }
}

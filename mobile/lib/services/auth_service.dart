import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/app_models.dart';
import 'api_service.dart';
import 'offline_store.dart';

class AppSession extends ChangeNotifier {
  AppSession({required this.api, required this.offlineStore});

  final ApiService api;
  final OfflineStore offlineStore;
  AppUser? user;
  ThemeMode themeMode = ThemeMode.system;
  bool syncing = false;
  int pendingScans = 0;
  String sheetLanguage = 'en';
  String deviceId = 'mobile-device';
  String serverUrl = 'http://10.0.2.2:8000';

  bool get isSignedIn => api.token != null && user != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    serverUrl = prefs.getString('server_url') ?? api.baseUrl;
    api.setBaseUrl(serverUrl);
    final token = prefs.getString('token');
    if (token != null) {
      api.setToken(token);
      final role = prefs.getString('role') ?? 'teacher';
      user = AppUser(
        id: prefs.getInt('user_id') ?? 1,
        email: prefs.getString('email') ?? 'teacher@example.com',
        fullName: prefs.getString('full_name') ?? 'Teacher',
        role: role,
        schoolId: prefs.getInt('school_id'),
      );
    }
    sheetLanguage = prefs.getString('sheet_language') ?? 'en';
    deviceId = prefs.getString('device_id') ?? const Uuid().v4();
    await prefs.setString('device_id', deviceId);
    pendingScans = await offlineStore.unsyncedCount();
  }

  Future<void> login(String email, String password) async {
    user = await api.login(email, password);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', api.token!);
    await prefs.setInt('user_id', user!.id);
    await prefs.setString('email', user!.email);
    await prefs.setString('full_name', user!.fullName);
    await prefs.setString('role', user!.role);
    if (user!.schoolId != null) {
      await prefs.setInt('school_id', user!.schoolId!);
    }
    notifyListeners();
  }

  Future<void> setServerUrl(String value) async {
    api.setBaseUrl(value);
    serverUrl = api.baseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', serverUrl);
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final savedServerUrl = prefs.getString('server_url') ?? serverUrl;
    await prefs.clear();
    await prefs.setString('server_url', savedServerUrl);
    api.setToken(null);
    user = null;
    notifyListeners();
  }

  void toggleTheme() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  Future<void> setSheetLanguage(String value) async {
    sheetLanguage = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sheet_language', value);
    notifyListeners();
  }

  Future<void> syncOfflineScans() async {
    final payloads = await offlineStore.unsyncedPayloads();
    if (payloads.isEmpty) {
      pendingScans = 0;
      notifyListeners();
      return;
    }
    syncing = true;
    notifyListeners();
    final response = await api.syncScans(payloads);
    final synced = (response['synced'] as List? ?? [])
        .where((item) =>
            item['status'] == 'synced' || item['status'] == 'already_synced')
        .map((item) => item['offline_scan_id'] as String);
    await offlineStore.markSynced(synced);
    pendingScans = await offlineStore.unsyncedCount();
    syncing = false;
    notifyListeners();
  }

  Future<void> refreshPendingScans() async {
    pendingScans = await offlineStore.unsyncedCount();
    notifyListeners();
  }
}

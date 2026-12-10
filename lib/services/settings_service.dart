
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';

class SettingsService {
  Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    const d = AppSettings();

    return AppSettings(
      themeMode:
          ThemeMode.values.asNameMap()[p.getString('themeMode')] ??
              d.themeMode,
      minWeight: p.getDouble('minWeight') ?? d.minWeight,
      maxHumidity: p.getDouble('maxHumidity') ?? d.maxHumidity,
      targetWeight: p.getDouble('targetWeight') ?? d.targetWeight,
      autoMode: p.getBool('autoMode') ?? d.autoMode,
      notifications: p.getBool('notifications') ?? d.notifications,
    );
  }

  Future<void> save(AppSettings s) async {
    final p = await SharedPreferences.getInstance();

    await p.setString('themeMode', s.themeMode.name);
    await p.setDouble('minWeight', s.minWeight);
    await p.setDouble('maxHumidity', s.maxHumidity);
    await p.setDouble('targetWeight', s.targetWeight);
    await p.setBool('autoMode', s.autoMode);
    await p.setBool('notifications', s.notifications);
  }

  Future<bool> loadLoggedIn() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('loggedIn') ?? false;
  }

  Future<void> saveLoggedIn(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('loggedIn', value);
  }

  Future<String?> loadToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('authToken');
  }

  Future<void> saveToken(String? token) async {
    final p = await SharedPreferences.getInstance();

    if (token == null) {
      await p.remove('authToken');
    } else {
      await p.setString('authToken', token);
    }
  }

  // Menyimpan username pengguna yang sedang login.
  Future<void> saveUsername(String? username) async {
    final p = await SharedPreferences.getInstance();

    if (username == null || username.isEmpty) {
      await p.remove('authUsername');
    } else {
      await p.setString('authUsername', username);
    }
  }

  // Mengambil username pengguna.
  Future<String?> loadUsername() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('authUsername');
  }

  Future<bool> sendToDevice(AppSettings s) async => false;
}

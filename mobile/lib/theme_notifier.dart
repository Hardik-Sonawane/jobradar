import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simple notifier that holds the current [ThemeMode] and persists it.
class ThemeNotifier extends ChangeNotifier {
  ThemeMode _mode;

  ThemeNotifier(this._mode);

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> toggle() async {
    _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme', isDark ? 'dark' : 'light');
  }

  static Future<ThemeNotifier> fromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('app_theme') ?? 'dark';
    return ThemeNotifier(saved == 'light' ? ThemeMode.light : ThemeMode.dark);
  }
}

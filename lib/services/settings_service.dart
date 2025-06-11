import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  late final SharedPreferences _prefs;

  static const String _themeKey = 'theme_mode';
  static const String _pingTimeoutKey = 'ping_timeout';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Theme Settings
  ThemeMode getThemeMode() {
    final themeString = _prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (e) => e.toString() == themeString,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode theme) async {
    await _prefs.setString(_themeKey, theme.toString());
  }

  // Ping Timeout Settings
  int getPingTimeout() {
    // Default 500ms (minimum allowed value)
    return _prefs.getInt(_pingTimeoutKey) ?? 500;
  }

  Future<void> setPingTimeout(int timeout) async {
    await _prefs.setInt(_pingTimeoutKey, timeout);
  }
}

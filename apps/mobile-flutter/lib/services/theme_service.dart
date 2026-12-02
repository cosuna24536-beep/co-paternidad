import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_palettes.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService instance = ThemeService._internal();
  ThemeService._internal();

  static const String _themePrefKey = 'user_theme_mode';
  static const String _legacyPalettePrefKey = 'user_palette_id';
  ThemeMode _themeMode = ThemeMode.light;

  AppPalette get palette => AppPalettes.oceano;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  bool isDark(BuildContext context) => _themeMode == ThemeMode.dark;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_themePrefKey);
      _themeMode = savedMode == 'dark' ? ThemeMode.dark : ThemeMode.light;
      // Migra preferencias heredadas de modo sistema y elimina la selección de paleta.
      if (savedMode == 'system') {
        await prefs.setString(_themePrefKey, 'light');
      }
      if (prefs.containsKey(_legacyPalettePrefKey)) {
        await prefs.remove(_legacyPalettePrefKey);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final normalized = mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    _themeMode = normalized;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themePrefKey,
        normalized == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  Future<void> toggleTheme([BuildContext? context]) async {
    await setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

final themeService = ThemeService.instance;

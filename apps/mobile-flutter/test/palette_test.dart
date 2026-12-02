import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await themeService.setThemeMode(ThemeMode.light);
  });

  test('la paleta fija es Oceano con crema claro y Oscuro oceano', () {
    expect(themeService.palette.id, 'oceano');
    expect(AppTheme.backgroundLight, const Color(0xFFFFF8F0));
    expect(AppTheme.surfaceLight, const Color(0xFFFFFFFF));
    expect(AppTheme.onSurfaceLight, const Color(0xFF1F2933));
    expect(AppTheme.onSurfaceVariantLight, const Color(0xFF465363));
    expect(AppTheme.primaryLight, const Color(0xFF1E3A8A));
    expect(AppTheme.primaryDeepLight, const Color(0xFF172E6E));
    expect(AppTheme.primarySoftLight, const Color(0xFFEBF2FF));
    expect(AppTheme.coralLight, const Color(0xFFFF6B4A));
    expect(AppTheme.amberLight, const Color(0xFFF59E0B));

    expect(AppTheme.backgroundDark, const Color(0xFF0B1526));
    expect(AppTheme.surfaceDark, const Color(0xFF13223D));
    expect(AppTheme.accentDark, const Color(0xFF1D4ED8));
    expect(AppTheme.primaryDark, const Color(0xFF93C5FD));
    expect(AppTheme.coralDark, const Color(0xFFFFA28B));
    expect(AppTheme.darkTheme.colorScheme.primary, const Color(0xFF93C5FD));
  });

  test('init migra ThemeMode.system a Claro y limpia user_palette_id', () async {
    SharedPreferences.setMockInitialValues({
      'user_theme_mode': 'system',
      'user_palette_id': 'coral_calido',
    });

    await themeService.init();

    expect(themeService.themeMode, ThemeMode.light);
    expect(themeService.palette.id, 'oceano');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_theme_mode'), 'light');
    expect(prefs.containsKey('user_palette_id'), isFalse);
  });

  test('setThemeMode alterna entre Claro y Oscuro y normaliza system a Claro', () async {
    var notifications = 0;
    void listener() => notifications++;
    themeService.addListener(listener);
    addTearDown(() => themeService.removeListener(listener));

    await themeService.setThemeMode(ThemeMode.dark);
    expect(themeService.themeMode, ThemeMode.dark);
    expect(themeService.isDarkMode, isTrue);

    await themeService.setThemeMode(ThemeMode.system);
    expect(themeService.themeMode, ThemeMode.light);
    expect(themeService.isDarkMode, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_theme_mode'), 'light');
    expect(notifications, 2);
  });

  test('toggleTheme alterna solo entre Claro y Oscuro', () async {
    await themeService.setThemeMode(ThemeMode.light);
    await themeService.toggleTheme();
    expect(themeService.themeMode, ThemeMode.dark);
    await themeService.toggleTheme();
    expect(themeService.themeMode, ThemeMode.light);
  });
}

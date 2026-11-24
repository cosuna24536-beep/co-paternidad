import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_palettes.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await themeService.setPalette(AppPalettes.oceano);
  });

  test('por defecto es Oceano con crema claro y Oscuro oceano', () {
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

  test('cambiar de tema cambia ThemeData y notifica', () async {
    var n = 0;
    themeService.addListener(() => n++);
    await themeService.setPalette(AppPalettes.coralCalido);
    expect(n, 1);
    expect(AppTheme.lightTheme.colorScheme.primary, const Color(0xFFE85D3D));
    expect(AppTheme.darkTheme.colorScheme.primary, const Color(0xFFF97066));
    expect(AppTheme.lightTheme.scaffoldBackgroundColor,
        const Color(0xFFFFF7ED));
  });

  test('Menos azul: azul solo en boton principal', () async {
    await themeService.setPalette(AppPalettes.menosAzul);
    expect(AppTheme.lightTheme.scaffoldBackgroundColor,
        const Color(0xFFFAF4E8));
    expect(AppTheme.accentLight, const Color(0xFF2563EB));
    expect(AppTheme.lightTheme.colorScheme.primary,
        isNot(const Color(0xFF2563EB)));
  });

  test('la eleccion persiste y se restaura con init', () async {
    await themeService.setPalette(AppPalettes.verdeAzulado);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_palette_id'), 'verde_azulado');
    await themeService.setPalette(AppPalettes.oceano);
    await prefs.setString('user_palette_id', 'azul_suave');
    await themeService.init();
    expect(themeService.palette.id, 'azul_suave');
    expect(AppTheme.lightTheme.colorScheme.primary, const Color(0xFF2563EB));
  });

  test('id desconocido cae en Oceano', () {
    expect(AppPalettes.byId('x').id, 'oceano');
    expect(AppPalettes.all.length, 6);
  });
}

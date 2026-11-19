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
    await themeService.setPalette(AppPalettes.produccion);
  });

  test('por defecto es Produccion con los azules actuales', () {
    expect(themeService.palette.id, 'produccion');
    expect(AppTheme.primaryDark, const Color(0xFF3B82F6));
    expect(AppTheme.primaryLight, const Color(0xFF1D4ED8));
    expect(AppTheme.backgroundDark, const Color(0xFF121316));
    expect(AppTheme.darkTheme.colorScheme.primary, const Color(0xFF3B82F6));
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
    await themeService.setPalette(AppPalettes.produccion);
    await prefs.setString('user_palette_id', 'azul_suave');
    await themeService.init();
    expect(themeService.palette.id, 'azul_suave');
    expect(AppTheme.lightTheme.colorScheme.primary, const Color(0xFF2563EB));
  });

  test('id desconocido cae en Produccion', () {
    expect(AppPalettes.byId('x').id, 'produccion');
    expect(AppPalettes.all.length, 5);
  });
}

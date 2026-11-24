import 'dart:io';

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

  test('Oscuro oceano tiene los valores exactos', () {
    expect(AppTheme.backgroundDark, const Color(0xFF0B1526));
    expect(AppTheme.surfaceDark, const Color(0xFF13223D));
    expect(AppTheme.accentDark, const Color(0xFF1D4ED8));
    expect(AppTheme.primaryDark, const Color(0xFF93C5FD));
    expect(AppTheme.coralDark, const Color(0xFFFFA28B));
    expect(AppTheme.amberDark, const Color(0xFFFCD34D));
  });

  test('Produccion oscuro conserva los valores exactos', () async {
    await themeService.setPalette(AppPalettes.produccion);
    expect(AppTheme.backgroundDark, const Color(0xFF121316));
    expect(AppTheme.surfaceDark, const Color(0xFF1C1E22));
    expect(AppTheme.surfaceElevatedDark, const Color(0xFF252830));
    expect(AppTheme.primaryDark, const Color(0xFF3B82F6));
    expect(AppTheme.primaryDeepDark, const Color(0xFF1D4ED8));
    expect(AppTheme.secondaryDark, const Color(0xFF22C55E));
    expect(AppTheme.tertiaryDark, const Color(0xFFD97706));
    expect(AppTheme.onSurfaceDark, const Color(0xFFF9FAFB));
    expect(AppTheme.onSurfaceVariantDark, const Color(0xFF9CA3AF));
  });

  test('los roles de pantalla siguen el tema elegido', () async {
    await themeService.setPalette(AppPalettes.coralCalido);
    expect(AppTheme.primaryLight, const Color(0xFFE85D3D));
    expect(AppTheme.onSurfaceVariantDark, AppPalettes.coralCalido.dark.onSurfaceVariant);
    expect(AppTheme.categoryPalette.first, const Color(0xFFE85D3D));
  });

  test('pantallas y widgets no escriben neutros ni azules a mano', () {
    final banned = RegExp(
      r'Color\(0x[Ff][Ff](94A3B8|64748B|334155|1E293B|E2E8F0|F1F5F9|0F172A|'
      r'0058BE|3B82F6|60A5FA|2563EB|1D4ED8|10B981|16A34A|F59E0B|D97706)\)',
      caseSensitive: false,
    );
    final hits = <String>[];
    for (final dir in ['lib/screens', 'lib/widgets']) {
      for (final f in Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        if (banned.hasMatch(f.readAsStringSync())) hits.add(f.path);
      }
    }
    expect(hits, isEmpty);
  });
}

import 'package:flutter/material.dart';

/// Colores de un tema en un modo (claro u oscuro).
class PaletteColors {
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color outline;
  final Color onSurface;
  final Color onSurfaceVariant;

  /// Color del boton principal y de la pestana activa (en la mayoria de
  /// temas es igual a [primary]; "Menos azul" lo separa).
  final Color accent;

  /// Azul profundo (rellenos oscuros, banners). Por defecto igual a [primary].
  final Color primaryDeep;

  const PaletteColors({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.outline,
    required this.onSurface,
    required this.onSurfaceVariant,
    Color? accent,
    Color? primaryDeep,
  })  : accent = accent ?? primary,
        primaryDeep = primaryDeep ?? primary;
}

class AppPalette {
  final String id;
  final String name;
  final String description;
  final PaletteColors light;
  final PaletteColors dark;

  const AppPalette({
    required this.id,
    required this.name,
    required this.description,
    required this.light,
    required this.dark,
  });

  PaletteColors of(Brightness b) => b == Brightness.dark ? dark : light;
}

class AppPalettes {
  static const String defaultId = 'produccion';

  static const AppPalette produccion = AppPalette(
    id: 'produccion',
    name: 'Producción',
    description: 'Azul de siempre',
    light: PaletteColors(
      primary: Color(0xFF1D4ED8),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFF8F9FA),
      surface: Color(0xFFFFFFFF),
      surfaceElevated: Color(0xFFFFFFFF),
      outline: Color(0xFFE5E7EB),
      onSurface: Color(0xFF0F172A),
      onSurfaceVariant: Color(0xFF64748B),
    ),
    dark: PaletteColors(
      primary: Color(0xFF3B82F6),
      primaryDeep: Color(0xFF1D4ED8),
      secondary: Color(0xFF22C55E),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF121316),
      surface: Color(0xFF1C1E22),
      surfaceElevated: Color(0xFF252830),
      outline: Color(0xFF2B303A),
      onSurface: Color(0xFFF9FAFB),
      onSurfaceVariant: Color(0xFF9CA3AF),
    ),
  );

  static const AppPalette menosAzul = AppPalette(
    id: 'menos_azul',
    name: 'Menos azul',
    description: 'Neutros cálidos, azul solo en lo principal',
    light: PaletteColors(
      primary: Color(0xFF44403C),
      accent: Color(0xFF2563EB),
      secondary: Color(0xFF16A34A),
      tertiary: Color(0xFFB45309),
      background: Color(0xFFFAF4E8),
      surface: Color(0xFFFFFDF8),
      surfaceElevated: Color(0xFFFFFDF8),
      outline: Color(0xFFE7DFCF),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF8A7D6B),
    ),
    dark: PaletteColors(
      primary: Color(0xFFD6D3D1),
      accent: Color(0xFF3B82F6),
      secondary: Color(0xFF22C55E),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF1C1917),
      surface: Color(0xFF292524),
      surfaceElevated: Color(0xFF322E2B),
      outline: Color(0xFF44403C),
      onSurface: Color(0xFFFAFAF9),
      onSurfaceVariant: Color(0xFFA8A29E),
    ),
  );

  static const AppPalette verdeAzulado = AppPalette(
    id: 'verde_azulado',
    name: 'Verde azulado',
    description: 'Calmo y fresco',
    light: PaletteColors(
      primary: Color(0xFF0F766E),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFFAFAF9),
      surface: Color(0xFFFFFFFF),
      surfaceElevated: Color(0xFFFFFFFF),
      outline: Color(0xFFE7E5E4),
      onSurface: Color(0xFF1C1917),
      onSurfaceVariant: Color(0xFF78716C),
    ),
    dark: PaletteColors(
      primary: Color(0xFF2DD4BF),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF101414),
      surface: Color(0xFF181D1D),
      surfaceElevated: Color(0xFF222828),
      outline: Color(0xFF2C3434),
      onSurface: Color(0xFFF5F5F4),
      onSurfaceVariant: Color(0xFF9CA3A0),
    ),
  );

  static const AppPalette coralCalido = AppPalette(
    id: 'coral_calido',
    name: 'Coral cálido',
    description: 'Cercano y acogedor',
    light: PaletteColors(
      primary: Color(0xFFE85D3D),
      secondary: Color(0xFF0D9488),
      tertiary: Color(0xFFF59E0B),
      background: Color(0xFFFFF7ED),
      surface: Color(0xFFFFFCF8),
      surfaceElevated: Color(0xFFFFFCF8),
      outline: Color(0xFFF1E1CE),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF78716C),
    ),
    dark: PaletteColors(
      primary: Color(0xFFF97066),
      secondary: Color(0xFF0D9488),
      tertiary: Color(0xFFF59E0B),
      background: Color(0xFF1A1412),
      surface: Color(0xFF241C19),
      surfaceElevated: Color(0xFF2E2420),
      outline: Color(0xFF3D302B),
      onSurface: Color(0xFFFAF5F0),
      onSurfaceVariant: Color(0xFFA8998F),
    ),
  );

  static const AppPalette azulSuave = AppPalette(
    id: 'azul_suave',
    name: 'Azul suave',
    description: 'Azul con neutros cálidos',
    light: PaletteColors(
      primary: Color(0xFF2563EB),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFFAF7F2),
      surface: Color(0xFFFFFDF9),
      surfaceElevated: Color(0xFFFFFDF9),
      outline: Color(0xFFE8E0D4),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF78716C),
    ),
    dark: PaletteColors(
      primary: Color(0xFF60A5FA),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF161412),
      surface: Color(0xFF201D1A),
      surfaceElevated: Color(0xFF2A2622),
      outline: Color(0xFF3A3530),
      onSurface: Color(0xFFFAF7F2),
      onSurfaceVariant: Color(0xFFA8A29E),
    ),
  );

  static const List<AppPalette> all = [
    produccion,
    menosAzul,
    verdeAzulado,
    coralCalido,
    azulSuave,
  ];

  static AppPalette byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => produccion);
}

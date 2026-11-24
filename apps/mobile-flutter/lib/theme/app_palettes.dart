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

  /// Color del botón principal y de la pestaña activa.
  final Color accent;

  /// Azul profundo / estado hover o relleno destacado.
  final Color primaryDeep;

  /// Superficie suave tintada del primario (chips, badges, resaltados).
  final Color primarySoft;

  /// Superficie atenuada para bloques secundarios.
  final Color surfaceMuted;

  /// Acento cálido coral para acciones secundarias y calidez.
  final Color coral;

  /// Fondo suave coral.
  final Color coralSoft;

  /// Color de aviso ámbar.
  final Color amber;

  /// Fondo suave ámbar.
  final Color amberSoft;

  /// Fondo de la barra flotante tipo píldora.
  final Color navPill;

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
    Color? primarySoft,
    Color? surfaceMuted,
    Color? coral,
    Color? coralSoft,
    Color? amber,
    Color? amberSoft,
    Color? navPill,
  })  : accent = accent ?? primary,
        primaryDeep = primaryDeep ?? primary,
        primarySoft = primarySoft ?? surfaceElevated,
        surfaceMuted = surfaceMuted ?? background,
        coral = coral ?? const Color(0xFFFF6B4A),
        coralSoft = coralSoft ?? const Color(0xFFFFF0EB),
        amber = amber ?? tertiary,
        amberSoft = amberSoft ?? const Color(0xFFFEF7E7),
        navPill = navPill ?? onSurface;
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
  static const String defaultId = 'oceano';

  /// Paleta principal CoParenting MX (crema cálido + azul océano / Oscuro océano).
  static const AppPalette oceano = AppPalette(
    id: 'oceano',
    name: 'Océano',
    description: 'Crema cálido, azul océano y Oscuro océano',
    light: PaletteColors(
      primary: Color(0xFF1E3A8A),
      primaryDeep: Color(0xFF172E6E),
      primarySoft: Color(0xFFEBF2FF),
      accent: Color(0xFF1E3A8A),
      secondary: Color(0xFFFF6B4A),
      coral: Color(0xFFFF6B4A),
      coralSoft: Color(0xFFFFF0EB),
      tertiary: Color(0xFFF59E0B),
      amber: Color(0xFFF59E0B),
      amberSoft: Color(0xFFFEF7E7),
      background: Color(0xFFFFF8F0),
      surface: Color(0xFFFFFFFF),
      surfaceElevated: Color(0xFFFFFFFF),
      surfaceMuted: Color(0xFFF7F1E8),
      outline: Color(0xFFE6DCCE),
      onSurface: Color(0xFF1F2933),
      onSurfaceVariant: Color(0xFF465363),
      navPill: Color(0xFF1E3A8A),
    ),
    dark: PaletteColors(
      primary: Color(0xFF93C5FD),
      primaryDeep: Color(0xFF1D4ED8),
      primarySoft: Color(0xFF1D355C),
      accent: Color(0xFF1D4ED8),
      secondary: Color(0xFFFFA28B),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3E1F1A),
      tertiary: Color(0xFFFCD34D),
      amber: Color(0xFFFCD34D),
      amberSoft: Color(0xFF3A2B12),
      background: Color(0xFF0B1526),
      surface: Color(0xFF13223D),
      surfaceElevated: Color(0xFF192C4D),
      surfaceMuted: Color(0xFF192C4D),
      outline: Color(0xFF233960),
      onSurface: Color(0xFFF4F1EA),
      onSurfaceVariant: Color(0xFFC8D6E8),
      navPill: Color(0xFF13223D),
    ),
  );

  static const AppPalette produccion = AppPalette(
    id: 'produccion',
    name: 'Producción',
    description: 'Azul de siempre',
    light: PaletteColors(
      primary: Color(0xFF1D4ED8),
      primarySoft: Color(0xFFEBF2FF),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFF8F9FA),
      surface: Color(0xFFFFFFFF),
      surfaceElevated: Color(0xFFFFFFFF),
      surfaceMuted: Color(0xFFF1F5F9),
      outline: Color(0xFFE5E7EB),
      onSurface: Color(0xFF0F172A),
      onSurfaceVariant: Color(0xFF64748B),
      navPill: Color(0xFF0F172A),
    ),
    dark: PaletteColors(
      primary: Color(0xFF3B82F6),
      primaryDeep: Color(0xFF1D4ED8),
      primarySoft: Color(0xFF1E3A5F),
      secondary: Color(0xFF22C55E),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF121316),
      surface: Color(0xFF1C1E22),
      surfaceElevated: Color(0xFF252830),
      surfaceMuted: Color(0xFF252830),
      outline: Color(0xFF2B303A),
      onSurface: Color(0xFFF9FAFB),
      onSurfaceVariant: Color(0xFF9CA3AF),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3A201D),
      amberSoft: Color(0xFF332813),
      navPill: Color(0xFF252830),
    ),
  );

  static const AppPalette menosAzul = AppPalette(
    id: 'menos_azul',
    name: 'Menos azul',
    description: 'Neutros cálidos, azul solo en lo principal',
    light: PaletteColors(
      primary: Color(0xFF44403C),
      primarySoft: Color(0xFFF3ECE1),
      accent: Color(0xFF2563EB),
      secondary: Color(0xFF16A34A),
      tertiary: Color(0xFFB45309),
      background: Color(0xFFFAF4E8),
      surface: Color(0xFFFFFDF8),
      surfaceElevated: Color(0xFFFFFDF8),
      surfaceMuted: Color(0xFFF3ECE1),
      outline: Color(0xFFE7DFCF),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF8A7D6B),
      navPill: Color(0xFF292524),
    ),
    dark: PaletteColors(
      primary: Color(0xFFD6D3D1),
      primarySoft: Color(0xFF322E2B),
      accent: Color(0xFF3B82F6),
      secondary: Color(0xFF22C55E),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF1C1917),
      surface: Color(0xFF292524),
      surfaceElevated: Color(0xFF322E2B),
      surfaceMuted: Color(0xFF322E2B),
      outline: Color(0xFF44403C),
      onSurface: Color(0xFFFAFAF9),
      onSurfaceVariant: Color(0xFFA8A29E),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3E221D),
      amberSoft: Color(0xFF362A14),
      navPill: Color(0xFF322E2B),
    ),
  );

  static const AppPalette verdeAzulado = AppPalette(
    id: 'verde_azulado',
    name: 'Verde azulado',
    description: 'Calmo y fresco',
    light: PaletteColors(
      primary: Color(0xFF0F766E),
      primarySoft: Color(0xFFE6F4F1),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFFAFAF9),
      surface: Color(0xFFFFFFFF),
      surfaceElevated: Color(0xFFFFFFFF),
      surfaceMuted: Color(0xFFF2F5F4),
      outline: Color(0xFFE7E5E4),
      onSurface: Color(0xFF1C1917),
      onSurfaceVariant: Color(0xFF78716C),
      navPill: Color(0xFF134E4A),
    ),
    dark: PaletteColors(
      primary: Color(0xFF2DD4BF),
      primarySoft: Color(0xFF163533),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF101414),
      surface: Color(0xFF181D1D),
      surfaceElevated: Color(0xFF222828),
      surfaceMuted: Color(0xFF222828),
      outline: Color(0xFF2C3434),
      onSurface: Color(0xFFF5F5F4),
      onSurfaceVariant: Color(0xFF9CA3A0),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3A201D),
      amberSoft: Color(0xFF362A14),
      navPill: Color(0xFF222828),
    ),
  );

  static const AppPalette coralCalido = AppPalette(
    id: 'coral_calido',
    name: 'Coral cálido',
    description: 'Cercano y acogedor',
    light: PaletteColors(
      primary: Color(0xFFE85D3D),
      primarySoft: Color(0xFFFFF0EB),
      secondary: Color(0xFF0D9488),
      tertiary: Color(0xFFF59E0B),
      background: Color(0xFFFFF7ED),
      surface: Color(0xFFFFFCF8),
      surfaceElevated: Color(0xFFFFFCF8),
      surfaceMuted: Color(0xFFF9EFE4),
      outline: Color(0xFFF1E1CE),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF78716C),
      navPill: Color(0xFF292524),
    ),
    dark: PaletteColors(
      primary: Color(0xFFF97066),
      primarySoft: Color(0xFF3D211D),
      secondary: Color(0xFF0D9488),
      tertiary: Color(0xFFF59E0B),
      background: Color(0xFF1A1412),
      surface: Color(0xFF241C19),
      surfaceElevated: Color(0xFF2E2420),
      surfaceMuted: Color(0xFF2E2420),
      outline: Color(0xFF3D302B),
      onSurface: Color(0xFFFAF5F0),
      onSurfaceVariant: Color(0xFFA8998F),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3E201B),
      amberSoft: Color(0xFF362A14),
      navPill: Color(0xFF2E2420),
    ),
  );

  static const AppPalette azulSuave = AppPalette(
    id: 'azul_suave',
    name: 'Azul suave',
    description: 'Azul con neutros cálidos',
    light: PaletteColors(
      primary: Color(0xFF2563EB),
      primarySoft: Color(0xFFEBF2FF),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFFFAF7F2),
      surface: Color(0xFFFFFDF9),
      surfaceElevated: Color(0xFFFFFDF9),
      surfaceMuted: Color(0xFFF3EEE6),
      outline: Color(0xFFE8E0D4),
      onSurface: Color(0xFF292524),
      onSurfaceVariant: Color(0xFF78716C),
      navPill: Color(0xFF1E3A8A),
    ),
    dark: PaletteColors(
      primary: Color(0xFF60A5FA),
      primarySoft: Color(0xFF1D314F),
      secondary: Color(0xFF059669),
      tertiary: Color(0xFFD97706),
      background: Color(0xFF161412),
      surface: Color(0xFF201D1A),
      surfaceElevated: Color(0xFF2A2622),
      surfaceMuted: Color(0xFF2A2622),
      outline: Color(0xFF3A3530),
      onSurface: Color(0xFFFAF7F2),
      onSurfaceVariant: Color(0xFFA8A29E),
      coral: Color(0xFFFFA28B),
      coralSoft: Color(0xFF3A201D),
      amberSoft: Color(0xFF362A14),
      navPill: Color(0xFF2A2622),
    ),
  );

  static const List<AppPalette> all = [
    oceano,
    produccion,
    menosAzul,
    verdeAzulado,
    coralCalido,
    azulSuave,
  ];

  static AppPalette byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => oceano);
}

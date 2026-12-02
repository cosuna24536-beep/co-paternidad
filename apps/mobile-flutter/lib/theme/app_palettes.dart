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
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Paleta Claro: "Serenidad Editorial" (Warm Alabaster & Baltic Navy) ──
  static const Color primaryLight = Color(0xFF163B68); // Deep Baltic Navy
  static const Color secondaryLight = Color(0xFF0F766E); // Botanical Sage / Teal
  static const Color tertiaryLight = Color(0xFFB45309); // Warm Ochre / Terracotta
  static const Color backgroundLight = Color(0xFFF6F5F1); // Warm Stone / Alabaster
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceSubtleLight = Color(0xFFEFEDE7);
  static const Color outlineLight = Color(0xFFE2DFD7);
  static const Color onSurfaceLight = Color(0xFF14181F);
  static const Color onSurfaceVariantLight = Color(0xFF575E68);

  // ── Paleta Oscuro: "Obsidian Slate & Soft Jade" ──
  static const Color primaryDark = Color(0xFF6FA8FF);
  static const Color secondaryDark = Color(0xFF2DD4BF);
  static const Color tertiaryDark = Color(0xFFF59E0B);
  static const Color backgroundDark = Color(0xFF0B0F17);
  static const Color surfaceDark = Color(0xFF131A26);
  static const Color surfaceSubtleDark = Color(0xFF1A2333);
  static const Color outlineDark = Color(0xFF232E42);
  static const Color onSurfaceDark = Color(0xFFF3F4F6);
  static const Color onSurfaceVariantDark = Color(0xFF9CA3AF);

  static const Color errorColor = Color(0xFFDC2626);

  /// Tipografía editorial cálida para encabezados clave (evita el look frío/genérico)
  static TextStyle displaySerif({
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.15,
  }) {
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: -0.4,
    );
  }

  /// Tipografía monoespaciada técnica para importes, porcentajes y folios SHA-256
  static TextStyle monoFigures({
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = -0.3,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData get lightTheme {
    final baseText = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: onSurfaceLight,
      displayColor: onSurfaceLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primaryLight,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFDCE7F5),
        onPrimaryContainer: Color(0xFF0D2747),
        secondary: secondaryLight,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFD9F2EE),
        onSecondaryContainer: Color(0xFF084C46),
        tertiary: tertiaryLight,
        onTertiary: Colors.white,
        tertiaryContainer: Color(0xFFFEF3C7),
        onTertiaryContainer: Color(0xFF78350F),
        error: errorColor,
        onError: Colors.white,
        surface: surfaceLight,
        onSurface: onSurfaceLight,
        surfaceContainerHighest: surfaceSubtleLight,
        onSurfaceVariant: onSurfaceVariantLight,
        outline: outlineLight,
        outlineVariant: Color(0xFFEAE7DF),
      ),
      scaffoldBackgroundColor: backgroundLight,
      textTheme: baseText,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundLight,
        foregroundColor: onSurfaceLight,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLight,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurfaceLight,
          side: const BorderSide(color: outlineLight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: outlineLight, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Color(0xFF646C79), fontSize: 14),
        prefixIconColor: const Color(0xFF575E68),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outlineLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outlineLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryLight, width: 1.6),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: onSurfaceDark,
      displayColor: onSurfaceDark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: primaryDark,
        onPrimary: Color(0xFF081120),
        primaryContainer: Color(0xFF1A2B47),
        onPrimaryContainer: Color(0xFFD6E6FF),
        secondary: secondaryDark,
        onSecondary: Color(0xFF042F2E),
        secondaryContainer: Color(0xFF113835),
        onSecondaryContainer: Color(0xFF99F6E4),
        tertiary: tertiaryDark,
        onTertiary: Color(0xFF271300),
        tertiaryContainer: Color(0xFF3B2506),
        onTertiaryContainer: Color(0xFFFDE68A),
        error: errorColor,
        onError: Colors.white,
        surface: surfaceDark,
        onSurface: onSurfaceDark,
        surfaceContainerHighest: surfaceSubtleDark,
        onSurfaceVariant: onSurfaceVariantDark,
        outline: outlineDark,
        outlineVariant: Color(0xFF1E2738),
      ),
      scaffoldBackgroundColor: backgroundDark,
      textTheme: baseText,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundDark,
        foregroundColor: onSurfaceDark,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: const Color(0xFF081120),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurfaceDark,
          side: const BorderSide(color: outlineDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: outlineDark, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceSubtleDark,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
        prefixIconColor: const Color(0xFF9CA3AF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outlineDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: outlineDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryDark, width: 1.6),
        ),
      ),
    );
  }
}

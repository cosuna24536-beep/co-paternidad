import '../widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppSpacing {
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;

  static const SizedBox v4 = SizedBox(height: s4);
  static const SizedBox v8 = SizedBox(height: s8);
  static const SizedBox v12 = SizedBox(height: s12);
  static const SizedBox v16 = SizedBox(height: s16);
  static const SizedBox v24 = SizedBox(height: s24);
  static const SizedBox v32 = SizedBox(height: s32);

  static const SizedBox h4 = SizedBox(width: s4);
  static const SizedBox h8 = SizedBox(width: s8);
  static const SizedBox h12 = SizedBox(width: s12);
  static const SizedBox h16 = SizedBox(width: s16);
  static const SizedBox h24 = SizedBox(width: s24);
  static const SizedBox h32 = SizedBox(width: s32);
}

class AppRadius {
  static const double r12 = 12.0; // Chips, badges, tags
  static const double r16 = 16.0; // Botones, inputs, selectores
  static const double r24 = 24.0; // Tarjetas, tiles, containers, dock
  static const double r32 = 32.0; // Modales, bottom sheets

  static final BorderRadius br12 = BorderRadius.circular(r12);
  static final BorderRadius br16 = BorderRadius.circular(r16);
  static final BorderRadius br24 = BorderRadius.circular(r24);
  static final BorderRadius br32 = BorderRadius.circular(r32);
}

class AppTypography {
  static const double display44 = 44.0;
  static const double headline28 = 28.0;
  static const double title22 = 22.0;
  static const double body16 = 16.0;
  static const double label14 = 14.0;
  static const double caption12 = 12.0;

  static TextStyle sans({
    double fontSize = body16,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mono({
    double fontSize = body16,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

class AppTheme {
  // Paleta Claro (Nordic Pure Paper & Calma)
  static const Color primaryLight = Color(0xFF1D4ED8);
  static const Color secondaryLight = Color(0xFF059669);
  static const Color tertiaryLight = Color(0xFFD97706);
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color outlineLight = Color(0xFFE5E7EB);
  static const Color onSurfaceLight = Color(0xFF0F172A);
  static const Color onSurfaceVariantLight = Color(0xFF64748B);

  // Paleta Oscuro (Nordic Slate & Calma)
  static const Color primaryDark = Color(0xFF3B82F6);
  static const Color secondaryDark = Color(0xFF10B981);
  static const Color tertiaryDark = Color(0xFFF59E0B);
  static const Color backgroundDark = Color(0xFF121316);
  static const Color surfaceDark = Color(0xFF1C1E22);
  static const Color surfaceElevatedDark = Color(0xFF242830);
  static const Color outlineDark = Color(0xFF2B303A);
  static const Color onSurfaceDark = Color(0xFFF1F5F9);
  static const Color onSurfaceVariantDark = Color(0xFF94A3B8);

  static const Color errorColor = Color(0xFFEF4444);

  /// Paleta plana para categorías de gasto (donas / leyendas).
  static const List<Color> categoryPalette = [
    Color(0xFF1D4ED8),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFF0EA5E9),
    Color(0xFF475569),
    Color(0xFF0F766E),
    Color(0xFF94A3B8),
  ];

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primaryLight,
        onPrimary: Colors.white,
        secondary: secondaryLight,
        onSecondary: Colors.white,
        tertiary: tertiaryLight,
        onTertiary: Colors.white,
        error: errorColor,
        onError: Colors.white,
        surface: surfaceLight,
        onSurface: onSurfaceLight,
        onSurfaceVariant: onSurfaceVariantLight,
        outline: outlineLight,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: AppPageTransitionsBuilder(),
      }),
      scaffoldBackgroundColor: backgroundLight,
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: onSurfaceLight,
        displayColor: onSurfaceLight,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceLight,
        foregroundColor: onSurfaceLight,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLight,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 48),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurfaceLight,
          minimumSize: const Size(44, 48),
          side: const BorderSide(color: outlineLight),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.br24,
          side: BorderSide(color: outlineLight.withValues(alpha: 0.6), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Color(0xFF5A6678), fontSize: 14),
        prefixIconColor: const Color(0xFF546274),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: GoogleFonts.inter(
          fontSize: AppTypography.caption12,
          color: errorColor,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: primaryLight, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: errorColor, width: 2.0),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: primaryDark,
        onPrimary: Colors.white,
        secondary: secondaryDark,
        onSecondary: Colors.white,
        tertiary: tertiaryDark,
        onTertiary: Colors.white,
        error: errorColor,
        onError: Colors.white,
        surface: surfaceDark,
        onSurface: onSurfaceDark,
        onSurfaceVariant: onSurfaceVariantDark,
        outline: outlineDark,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: AppPageTransitionsBuilder(),
      }),
      scaffoldBackgroundColor: backgroundDark,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: onSurfaceDark,
        displayColor: onSurfaceDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        foregroundColor: onSurfaceDark,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 48),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurfaceDark,
          minimumSize: const Size(44, 48),
          side: const BorderSide(color: outlineDark),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.br24,
          side: BorderSide(color: outlineDark.withValues(alpha: 0.9), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevatedDark,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        prefixIconColor: const Color(0xFF94A3B8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: GoogleFonts.inter(
          fontSize: AppTypography.caption12,
          color: errorColor,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: outlineDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: outlineDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: primaryDark, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: const BorderSide(color: errorColor, width: 2.0),
        ),
      ),
    );
  }
}

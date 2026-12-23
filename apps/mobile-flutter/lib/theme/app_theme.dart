import '../widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palettes.dart';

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

  /// Quicksand para títulos, encabezados de sección y tarjetas (peso 600 o 700).
  static TextStyle display({
    double fontSize = title22,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.quicksand(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Nunito para cuerpo, etiquetas, botones y formularios.
  static TextStyle sans({
    double fontSize = body16,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.nunito(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }

  /// JetBrains Mono para cifras, códigos y horas cuando conviene ancho fijo.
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
    ).tabular;
  }

  /// Montos y cifras alineables: Nunito (digitos de ancho fijo de fabrica) con
  /// `tnum` solicitado por si la fuente cambia. Quicksand (display) NO es
  /// tabular, por eso los montos no deben usar [display].
  static TextStyle amount({
    double fontSize = body16,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? height,
    TextDecoration? decoration,
  }) {
    return sans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      decoration: decoration,
    ).tabular;
  }

  static TextTheme buildTextTheme(TextTheme base, Color color) {
    final body = GoogleFonts.nunitoTextTheme(base).apply(
      bodyColor: color,
      displayColor: color,
    );
    return body.copyWith(
      displayLarge: GoogleFonts.quicksand(
        textStyle: body.displayLarge,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      displayMedium: GoogleFonts.quicksand(
        textStyle: body.displayMedium,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      displaySmall: GoogleFonts.quicksand(
        textStyle: body.displaySmall,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      headlineLarge: GoogleFonts.quicksand(
        textStyle: body.headlineLarge,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      headlineMedium: GoogleFonts.quicksand(
        textStyle: body.headlineMedium,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      headlineSmall: GoogleFonts.quicksand(
        textStyle: body.headlineSmall,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      titleLarge: GoogleFonts.quicksand(
        textStyle: body.titleLarge,
        fontWeight: FontWeight.w700,
        color: color,
      ),
      titleMedium: GoogleFonts.quicksand(
        textStyle: body.titleMedium,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      titleSmall: GoogleFonts.quicksand(
        textStyle: body.titleSmall,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }
}

class AppTheme {
  /// Estilo de barras del sistema (estado y navegación) coherente con el fondo claro u oscuro.
  static SystemUiOverlayStyle systemOverlayStyle(bool isDark) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  /// Texto sobre un relleno de color: blanco si contrasta >= 3:1, si no oscuro.
  static Color onColor(Color bg) {
    final contrastWithWhite = 1.05 / (bg.computeLuminance() + 0.05);
    return contrastWithWhite >= 3.0 ? Colors.white : const Color(0xFF0B1526);
  }

  static PaletteColors get _l => AppPalettes.oceano.light;
  static PaletteColors get _d => AppPalettes.oceano.dark;

  static PaletteColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _d : _l;

  /// Botón principal y pestaña activa.
  static Color get accentLight => _l.accent;
  static Color get accentDark => _d.accent;

  // Paleta fija Océano (ver app_palettes.dart).
  static Color get primaryDeepLight => _l.primaryDeep;
  static Color get primaryDeepDark => _d.primaryDeep;
  static Color get primarySoftLight => _l.primarySoft;
  static Color get primarySoftDark => _d.primarySoft;
  static Color get primaryLight => _l.primary;
  static Color get secondaryLight => _l.secondary;
  static Color get tertiaryLight => _l.tertiary;
  static Color get backgroundLight => _l.background;
  static Color get surfaceLight => _l.surface;
  static Color get surfaceElevatedLight => _l.surfaceElevated;
  static Color get surfaceMutedLight => _l.surfaceMuted;
  static Color get outlineLight => _l.outline;
  static Color get onSurfaceLight => _l.onSurface;
  static Color get onSurfaceVariantLight => _l.onSurfaceVariant;
  static Color get coralLight => _l.coral;
  static Color get coralSoftLight => _l.coralSoft;
  static Color get amberLight => _l.amber;
  static Color get amberSoftLight => _l.amberSoft;
  static Color get navPillLight => _l.navPill;

  static Color get primaryDark => _d.primary;
  static Color get secondaryDark => _d.secondary;
  static Color get tertiaryDark => _d.tertiary;
  static Color get backgroundDark => _d.background;
  static Color get surfaceDark => _d.surface;
  static Color get surfaceElevatedDark => _d.surfaceElevated;
  static Color get surfaceMutedDark => _d.surfaceMuted;
  static Color get outlineDark => _d.outline;
  static Color get onSurfaceDark => _d.onSurface;
  static Color get onSurfaceVariantDark => _d.onSurfaceVariant;
  static Color get coralDark => _d.coral;
  static Color get coralSoftDark => _d.coralSoft;
  static Color get amberDark => _d.amber;
  static Color get amberSoftDark => _d.amberSoft;
  static Color get navPillDark => _d.navPill;

  static const Color errorColor = Color(0xFFEF4444);

  // Tokens semanticos ad-hoc: mismos valores que ya se repetian como literales
  // en pantallas/widgets (Fase 2 tokens/WCAG), solo nombrados para quitar el
  // hardcode. No forman parte de la paleta oceano y no cambian el resultado
  // visual existente.

  /// Rojo destructivo (Borrar/Rechazar), ya documentado como excepcion fija.
  static const Color destructiveLight = Color(0xFFDC2626);
  static const Color destructiveDark = Color(0xFFF87171);
  static const Color destructiveBorderDark = Color(0xFFFCA5A5);

  /// Verde oficial de WhatsApp (marca de terceros, excepcion fija).
  static const Color whatsappGreen = Color(0xFF25D366);

  /// Acento morado reservado a contenido generado/asistido por IA.
  static const Color aiAccent = Color(0xFF7C3AED);
  static const Color aiAccentSoftBgLight = Color(0xFFFAF5FF);
  static const Color aiAccentSoftBorderLight = Color(0xFFE9D5FF);
  static const Color aiAccentTextLight = Color(0xFF6B21A8);

  /// Aviso ambar fijo (texto/fondo) distinto del ambar de la paleta oceano,
  /// usado en banners de aviso de Ajustes y custodia.
  static const Color warningTextLight = Color(0xFF92400E);
  static const Color warningBgLight = Color(0xFFFFFBEB);
  static const Color warningBgDark = Color(0xFF2D2310);

  /// Exito (banners de check-in de custodia y confirmaciones).
  static const Color successTextLight = Color(0xFF065F46);
  static const Color successTextDark = Color(0xFFA7F3D0);
  static const Color successBgLight = Color(0xFFECFDF5);
  static const Color successBgDark = Color(0xFF064E3B);
  static const Color successSnackbarBg = Color(0xFF1B5E20);

  /// Insignia de prueba gratis (Ajustes de Familia).
  static const Color trialBadgeBgDark = Color(0xFF312E81);
  static const Color trialBadgeFgDark = Color(0xFFA5B4FC);

  /// Alerta del dialogo de cerrar sesion / eliminar cuenta.
  static const Color logoutWarningColor = Color(0xFFE53935);

  /// Texto de alerta coral fija (tarjeta "Requiere tu atencion" en claro).
  static const Color alertCoralTextLight = Color(0xFFB91C1C);

  /// Texto positivo (coral de la paleta): claro usa el coral oscuro AA,
  /// oscuro conserva el coral de la paleta sin cambio.
  static Color positiveTextColor(bool isDark) =>
      isDark ? secondaryDark : alertCoralTextLight;

  /// Banner de error de "Cambiar contrasena" (claro/oscuro).
  static const Color passwordErrorBgLight = Color(0xFFFFF1F2);
  static const Color passwordErrorBgDark = Color(0xFF3B1818);
  static const Color passwordErrorBorderLight = Color(0xFFFECDD3);
  static const Color passwordErrorBorderDark = Color(0xFF7F1D1D);
  static const Color passwordErrorIcon = Color(0xFFE11D48);
  static const Color passwordErrorTextLight = Color(0xFF9F1239);
  static const Color passwordErrorTextDark = Color(0xFFFDA4AF);

  /// Colores fijos de categoría para el Centro de Actividad (mismos valores
  /// ya usados antes de la Fase 2 de tokens; solo se centralizaron aquí).
  static const Color activityAmber = Color(0xFF825100);
  static const Color activityPink = Color(0xFFC2185B);
  static const Color activityGreen = Color(0xFF006C49);
  static const Color activityRed = Color(0xFFB3261E);

  /// Paleta plana para categorías de gasto (donas / leyendas).
  static List<Color> get categoryPalette => [
    primaryLight,
    coralLight,
    amberLight,
    const Color(0xFF0EA5E9),
    const Color(0xFF475569),
    const Color(0xFF0F766E),
    const Color(0xFF94A3B8),
  ];

  static ChipThemeData _chipTheme(
    Color primary,
    Color primarySoft,
    Color outline,
    Color muted,
  ) {
    return ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: primarySoft,
      checkmarkColor: primary,
      side: BorderSide(color: outline),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
      labelStyle: AppTypography.sans(
        fontSize: AppTypography.label14,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
      secondaryLabelStyle: AppTypography.sans(
        fontSize: AppTypography.label14,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
    );
  }

  static SegmentedButtonThemeData _segmentedTheme(
    Color primary,
    Color primarySoft,
    Color outline,
    Color muted,
  ) {
    return SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? primarySoft
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : muted,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: outline)),
      ),
    );
  }

  static ThemeData get lightTheme {
    final textTheme = AppTypography.buildTextTheme(
      ThemeData.light().textTheme,
      onSurfaceLight,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: primaryLight,
        onPrimary: onColor(primaryLight),
        primaryContainer: primarySoftLight,
        onPrimaryContainer: primaryDeepLight,
        secondary: secondaryLight,
        onSecondary: onColor(secondaryLight),
        secondaryContainer: primarySoftLight,
        onSecondaryContainer: primaryLight,
        outlineVariant: outlineLight,
        surfaceContainerHighest: surfaceMutedLight,
        tertiary: tertiaryLight,
        onTertiary: onColor(tertiaryLight),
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
      chipTheme: _chipTheme(
        primaryLight,
        primarySoftLight,
        outlineLight,
        onSurfaceVariantLight,
      ),
      dividerTheme: DividerThemeData(color: outlineLight, thickness: 1, space: 16),
      tabBarTheme: TabBarThemeData(
        dividerColor: outlineLight,
        labelStyle: AppTypography.display(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTypography.sans(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w600,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentLight,
        foregroundColor: onColor(accentLight),
      ),
      segmentedButtonTheme: _segmentedTheme(
        primaryLight,
        primarySoftLight,
        outlineLight,
        onSurfaceVariantLight,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundLight,
        foregroundColor: onSurfaceLight,
        systemOverlayStyle: systemOverlayStyle(false),
        titleTextStyle: AppTypography.display(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: onSurfaceLight,
        ),
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentLight,
          foregroundColor: onColor(accentLight),
          textStyle: AppTypography.display(
            fontSize: AppTypography.label14,
            fontWeight: FontWeight.w700,
          ),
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
          textStyle: AppTypography.sans(
            fontSize: AppTypography.label14,
            fontWeight: FontWeight.w700,
          ),
          minimumSize: const Size(44, 48),
          side: BorderSide(color: outlineLight),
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
          side: BorderSide(color: outlineLight.withValues(alpha: 0.75), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        // Etiqueta persistente: no desaparece al escribir (mismo patron que
        // login/registro).
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: true,
        fillColor: surfaceLight,
        hintStyle: AppTypography.sans(
          color: onSurfaceVariantLight,
          fontSize: AppTypography.label14,
        ),
        prefixIconColor: onSurfaceVariantLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: AppTypography.sans(
          fontSize: AppTypography.caption12,
          color: errorColor,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: outlineLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: outlineLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: primaryLight, width: 1.6),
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
    final textTheme = AppTypography.buildTextTheme(
      ThemeData.dark().textTheme,
      onSurfaceDark,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: primaryDark,
        onPrimary: onColor(primaryDark),
        primaryContainer: primarySoftDark,
        onPrimaryContainer: primaryDark,
        secondary: secondaryDark,
        onSecondary: onColor(secondaryDark),
        secondaryContainer: primarySoftDark,
        onSecondaryContainer: primaryDark,
        outlineVariant: outlineDark,
        surfaceContainerHighest: surfaceMutedDark,
        tertiary: tertiaryDark,
        onTertiary: onColor(tertiaryDark),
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
      chipTheme: _chipTheme(
        primaryDark,
        primarySoftDark,
        outlineDark,
        onSurfaceVariantDark,
      ),
      dividerTheme: DividerThemeData(color: outlineDark, thickness: 1, space: 16),
      tabBarTheme: TabBarThemeData(
        dividerColor: outlineDark,
        labelStyle: AppTypography.display(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTypography.sans(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w600,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentDark,
        foregroundColor: onColor(accentDark),
      ),
      segmentedButtonTheme: _segmentedTheme(
        primaryDark,
        primarySoftDark,
        outlineDark,
        onSurfaceVariantDark,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundDark,
        foregroundColor: onSurfaceDark,
        systemOverlayStyle: systemOverlayStyle(true),
        titleTextStyle: AppTypography.display(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: onSurfaceDark,
        ),
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentDark,
          foregroundColor: onColor(accentDark),
          textStyle: AppTypography.display(
            fontSize: AppTypography.label14,
            fontWeight: FontWeight.w700,
          ),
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
          textStyle: AppTypography.sans(
            fontSize: AppTypography.label14,
            fontWeight: FontWeight.w700,
          ),
          minimumSize: const Size(44, 48),
          side: BorderSide(color: outlineDark),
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
        // Etiqueta persistente: no desaparece al escribir (mismo patron que
        // login/registro).
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: true,
        fillColor: surfaceElevatedDark,
        hintStyle: AppTypography.sans(
          color: onSurfaceVariantDark,
          fontSize: AppTypography.label14,
        ),
        prefixIconColor: onSurfaceVariantDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: AppTypography.sans(
          fontSize: AppTypography.caption12,
          color: errorColor,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: outlineDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: outlineDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.br16,
          borderSide: BorderSide(color: primaryDark, width: 1.6),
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

/// Cifras tabulares (`tnum`) para cualquier [TextStyle].
extension TabularFigures on TextStyle {
  TextStyle get tabular => copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/state_view.dart';

/// Razon WCAG real (luminancia relativa) entre texto y fondo opaco.
double _ratio(Color fg, Color bg) {
  final a = fg.computeLuminance();
  final b = bg.computeLuminance();
  final hi = a > b ? a : b;
  final lo = a > b ? b : a;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Fondos reales en claro.
  final pillBg = AppTheme.coralSoftLight; // pill "Por liquidar"
  final cardBg = AppTheme.backgroundLight; // _buildBalanceCard
  // Chip pending: color.withAlpha(0.12) sobre superficie del contenedor.
  final pendingTint = AppTheme.tertiaryLight.withValues(alpha: 0.12);
  final chipOnSurface = Color.alphaBlend(pendingTint, AppTheme.surfaceLight);
  final chipOnBackground = Color.alphaBlend(
    pendingTint,
    AppTheme.backgroundLight,
  );

  group('Gastos claro - AA 4.5:1', () {
    test('pill "Por liquidar" (texto vs coralSoft)', () {
      expect(
        _ratio(AppTheme.alertCoralTextLight, pillBg),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('chip "Por pagar" (texto pending vs fondo tintado real)', () {
      final fg = stateToneTextColor(StateTone.pending, false);
      expect(_ratio(fg, chipOnSurface), greaterThanOrEqualTo(4.5));
      expect(_ratio(fg, chipOnBackground), greaterThanOrEqualTo(4.5));
    });

    test('monto "Por liquidar" / "Le debes a" (vs fondo de tarjeta)', () {
      expect(
        _ratio(AppTheme.alertCoralTextLight, cardBg),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('regresion: el color previo NO cumplia (documenta el hallazgo)', () {
      expect(_ratio(AppTheme.coralLight, pillBg), lessThan(4.5));
      expect(_ratio(AppTheme.tertiaryLight, chipOnSurface), lessThan(4.5));
      expect(_ratio(AppTheme.coralLight, cardBg), lessThan(4.5));
    });
  });

  group('Otros acentos corregidos en claro (texto)', () {
    test('coral -> alertCoralTextLight sobre superficie/fondo/tinte coral', () {
      final tint = Color.alphaBlend(
        AppTheme.secondaryLight.withValues(alpha: 0.12),
        AppTheme.surfaceLight,
      );
      for (final bg in [AppTheme.surfaceLight, AppTheme.backgroundLight, tint]) {
        expect(
          _ratio(AppTheme.alertCoralTextLight, bg),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    test('ambar/naranja -> warningTextLight sobre superficies claras y tinte', () {
      final amberTint = Color.alphaBlend(
        const Color(0x1AFFC107),
        AppTheme.surfaceLight,
      );
      final orangeTint = Color.alphaBlend(
        const Color(0x26FF9800),
        AppTheme.surfaceLight,
      );
      for (final bg in [
        AppTheme.surfaceLight,
        AppTheme.backgroundLight,
        amberTint,
        orangeTint,
      ]) {
        expect(
          _ratio(AppTheme.warningTextLight, bg),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  group('Gastos oscuro - sin cambios', () {
    test('texto del chip pending en oscuro es el token original', () {
      expect(
        stateToneTextColor(StateTone.pending, true),
        stateToneColor(StateTone.pending, true),
      );
    });

    test('pending oscuro sigue cumpliendo AA sobre superficie oscura', () {
      final bg = Color.alphaBlend(
        AppTheme.tertiaryDark.withValues(alpha: 0.12),
        AppTheme.surfaceDark,
      );
      expect(
        _ratio(stateToneTextColor(StateTone.pending, true), bg),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('coral oscuro (monto) sobre tarjeta oscura >= 4.5', () {
      expect(
        _ratio(AppTheme.coralDark, AppTheme.surfaceElevatedDark),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/child_filter_bar.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

/// Razon de contraste WCAG (relativa a luminancia) entre dos colores.
/// Usa Color.computeLuminance(), que ya implementa la formula de la W3C.
double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Fase 2 — contraste AA 4.5:1 (tokens existentes)', () {
    test('texto secundario (onSurfaceVariant) sobre superficie, claro', () {
      expect(
        _contrastRatio(AppTheme.onSurfaceVariantLight, AppTheme.surfaceLight),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('texto secundario (onSurfaceVariant) sobre superficie, oscuro', () {
      expect(
        _contrastRatio(AppTheme.onSurfaceVariantDark, AppTheme.surfaceDark),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('onSurfaceDark sobre superficie oscura (antes Colors.white)', () {
      expect(
        _contrastRatio(AppTheme.onSurfaceDark, AppTheme.surfaceDark),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('texto de exito sobre su fondo, claro y oscuro', () {
      expect(
        _contrastRatio(AppTheme.successTextLight, AppTheme.successBgLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppTheme.successTextDark, AppTheme.successBgDark),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('texto de aviso (warning) sobre su fondo en claro', () {
      expect(
        _contrastRatio(AppTheme.warningTextLight, AppTheme.warningBgLight),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('icono ambar de "comprobante faltante" (antes 0xFFEA580C fijo)', () {
      // En oscuro ahora usa amberDark, pensado para fondos oscuros.
      expect(
        _contrastRatio(AppTheme.amberDark, AppTheme.surfaceDark),
        greaterThanOrEqualTo(3.0), // icono/no-texto: umbral AA de componentes graficos
      );
    });
  });

  group('Fase 2 — objetivo tactil minimo 44x44', () {
    testWidgets('chip de filtro de hijo/a cumple 44 de alto minimo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ChildFilterBar(
            children: const [
              {'id': '1', 'displayName': 'Mateo'},
            ],
            selectedChildId: null,
            onSelected: (_) {},
          ),
        ),
      );
      final inkWell = find.byType(InkWell).first;
      final size = tester.getSize(inkWell);
      expect(size.height, greaterThanOrEqualTo(44));
    });
  });
}

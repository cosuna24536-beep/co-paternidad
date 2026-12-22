import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

Widget _app() => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Builder(
    builder: (c) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.of(c).push(
            MaterialPageRoute(
              builder: (_) => const PaywallScreen(autoLoadStorePrices: false),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester t) async {
  await t.binding.setSurfaceSize(const Size(412, 2400));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(_app());
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  testWidgets('preseleccion: Esencial, nunca Plus por defecto', (t) async {
    await _open(t);
    expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
    expect(find.text('Comienza gratis · Plus IA'), findsNothing);
  });

  testWidgets('cierre X visible, 48 px y cierra sin culpa', (t) async {
    await _open(t);
    final close = find.byKey(const Key('paywall-close'));
    expect(close, findsOneWidget);
    expect(t.getSize(close).height, greaterThanOrEqualTo(44));
    expect(find.byTooltip('Cerrar'), findsOneWidget);
    expect(find.textContaining('No, prefiero'), findsNothing);
    expect(find.text('Quizá después'), findsOneWidget);
    await t.tap(close);
    await t.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('valor gratis y beneficios concretos, sin generico', (t) async {
    await _open(t);
    expect(find.byKey(const Key('paywall-free-value')), findsOneWidget);
    expect(find.textContaining('5 gastos'), findsWidgets);
    final b = find.byKey(const Key('paywall-benefits'));
    expect(b, findsOneWidget);
    expect(find.textContaining('Gastos 50/50 con comprobante'), findsOneWidget);
    expect(find.textContaining('Expediente en PDF'), findsOneWidget);
    expect(find.textContaining('Historial con fecha'), findsOneWidget);
  });

  testWidgets('precio y periodo en el boton con cifras tabulares', (t) async {
    await _open(t);
    final sel = t.widget<Text>(find.byKey(const Key('paywall-selected-plan')));
    expect(
      sel.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(sel.data, contains('/ mes'));
    // El precio grande de cada plan usa fuente mono tabular.
    final price = t.widget<Text>(find.text('\$69 MXN').first);
    expect(
      price.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });
}

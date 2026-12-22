import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

Widget _app() => MaterialApp(
      theme: AppTheme.lightTheme,
      home: const PaywallScreen(),
    );

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('muestra precios MXN y linea de tiempo', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 2400));
    await t.pumpWidget(_app());
    expect(find.text('\$119 MXN'), findsOneWidget);
    expect(find.text('\$69 MXN'), findsOneWidget);
    expect(find.text('MÁS COMPLETO'), findsOneWidget);
    expect(find.textContaining('30 días'), findsNothing);
    expect(find.textContaining('arantía'), findsNothing);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Día 5'), findsOneWidget);
    expect(find.textContaining('Primer cobro: \$69 MXN'), findsOneWidget);
    expect(find.text('Quizá después'), findsOneWidget);
    expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
    await t.tap(find.text('Plus IA'));
    await t.pumpAndSettle();
    expect(find.textContaining('Primer cobro: \$119 MXN'), findsOneWidget);
    expect(find.text('Comienza gratis · Plus IA'), findsOneWidget);
  });

  testWidgets('selector anual y plan Esencial actualizan precio y cobro',
      (t) async {
    await t.binding.setSurfaceSize(const Size(412, 2400));
    await t.pumpWidget(_app());
    await t.tap(find.textContaining('Anual'));
    await t.pumpAndSettle();
    expect(find.text('\$899 MXN'), findsOneWidget);
    expect(find.text('\$599 MXN'), findsOneWidget);
    expect(find.textContaining('Primer cobro: \$599 MXN al año'), findsOneWidget);
    expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
    await t.tap(find.text('Plus IA'));
    await t.pumpAndSettle();
    expect(find.textContaining('Primer cobro: \$899 MXN al año'), findsOneWidget);
  });
}

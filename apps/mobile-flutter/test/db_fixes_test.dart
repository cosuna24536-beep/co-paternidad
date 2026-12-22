import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/models/expense_logic.dart';

void main() {
  test('fecha limite: 24 h antes de medianoche local del dia pedido', () {
    final d = swapDeadline({
      'original_date': '2026-11-27',
      'expires_at': '2026-11-26T00:00:00Z',
    })!;
    expect(d, DateTime(2026, 11, 26));
    expect(d.isUtc, isFalse);
  });

  test('fecha limite sin original_date usa expires_at', () {
    expect(swapDeadline({'expires_at': '2026-11-20T18:00:00Z'}), isNotNull);
    expect(swapDeadline({}), isNull);
  });

  test('expires_at enviado = swapDeadline en UTC; pasado no se envia', () {
    final now = DateTime(2026, 11, 19, 12);
    final p = swapExpiresAtPayload('2026-11-27', now: now)!;
    expect(DateTime.parse(p), DateTime(2026, 11, 26).toUtc());
    expect(p.endsWith('Z'), isTrue);
    expect(swapExpiresAtPayload('2026-11-20', now: now), isNull);
  });

  test('balance de Inicio muestra cifra neta real', () {
    expect(balanceInsightLabel(1225, 0), 'Te deben \$1,225.00');
    expect(balanceInsightLabel(300, 925.5), 'Debes \$625.50');
    expect(balanceInsightLabel(0, 0), 'Al corriente');
  });

  testWidgets('selector de fecha en espanol', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => showDatePicker(
            context: c,
            initialDate: DateTime(2026, 11, 20),
            firstDate: DateTime(2026, 1, 1),
            lastDate: DateTime(2027, 1, 1),
          ),
          child: const Text('x'),
        ),
      ),
    ));
    await tester.tap(find.text('x'));
    await tester.pumpAndSettle();
    expect(find.textContaining('noviembre'), findsWidgets);
    expect(find.textContaining('November'), findsNothing);
  });
}

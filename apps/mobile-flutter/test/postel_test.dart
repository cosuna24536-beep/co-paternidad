import 'package:coparenting_flutter/models/form_hints.dart';
import 'package:coparenting_flutter/models/number_input.dart';
import 'package:coparenting_flutter/widgets/child_form_sheet.dart';
import 'package:coparenting_flutter/widgets/optional_date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseMoneyInput acepta formatos pegados', () {
    const ok = {
      r'$1,250.50': 1250.50,
      '1250,50': 1250.50,
      '1 250': 1250.0,
      r'$350': 350.0,
      '350 MXN': 350.0,
      '350MXN': 350.0,
      '1.250,50': 1250.50,
      r'$ 1,250': 1250.0,
      '1,250,000.00': 1250000.0,
      '1 250,50': 1250.50,
      '350.5': 350.5,
      '  350 pesos ': 350.0,
      'Total: \$1,250.50 MXN': 1250.50,
      '0': 0.0,
    };
    ok.forEach((raw, v) {
      test(raw, () {
        final r = parseMoneyInput(raw);
        expect(r.error, isNull, reason: raw);
        expect(r.value, closeTo(v, 0.0001));
      });
    });
  });

  group('parseMoneyInput rechaza con mensaje calmado', () {
    const bad = [
      '',
      'abc',
      '-350',
      '350 y 200',
      '350, 200',
      '1.250',
      '1,2,3',
      '1.2,3.4',
      '.50',
    ];
    for (final raw in bad) {
      test('"$raw"', () {
        final r = parseMoneyInput(raw);
        expect(r.value, isNull);
        expect(r.error, isNotNull);
        expect(r.error, contains('por ejemplo'));
      });
    }
  });

  test('medidas: separador unico es decimal', () {
    expect(parseMeasureInput('92,5').value, 92.5);
    expect(parseMeasureInput('14.250').value, 14.25);
    expect(parseMeasureInput('48').value, 48);
    expect(parseMeasureInput('1,2,3').value, isNull);
    expect(parseMeasureInput('abc').error, isNotNull);
  });

  test('pista del paso de monto usa el parser', () {
    String? hint(String a) =>
        expenseStepHint(step: 1, title: 'x', amount: a, childId: null);
    expect(hint(r'$1,250.50'), isNull);
    expect(hint('350 MXN'), isNull);
    expect(hint('abc'), isNotNull);
  });

  testWidgets('fecha de vacuna con selector nativo', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (c, setS) => OptionalDateField(
              label: 'Fecha aplicada',
              value: picked,
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
              onChanged: (d) => setS(() => picked = d),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Elegir fecha'), findsOneWidget);
    expect(find.textContaining('AAAA'), findsNothing);
    await tester.tap(find.byType(OptionalDateField));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    expect(formatYmd(picked!), matches(r'^\d{4}-\d{2}-\d{2}$'));
    expect(find.text(formatDmy(picked!)), findsOneWidget);
    await tester.tap(find.byTooltip('Quitar fecha'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });
}

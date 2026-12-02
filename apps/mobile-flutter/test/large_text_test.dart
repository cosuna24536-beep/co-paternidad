import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/widgets/custody_month_grid.dart';
import 'package:coparenting_flutter/widgets/home_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final scale in [0.8, 1.0, 1.3]) {
    testWidgets('rejilla mensual sin desbordes con letra $scale', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: CustodyMonthGrid(
                month: DateTime(2026, 12),
                today: DateTime(2026, 12, 2),
                selected: DateTime(2026, 12, 2),
                ownerOf: (d) => d.day.isEven ? DayOwner.me : DayOwner.other,
                isHoliday: (d) => d.day == 25,
                eventCount: (d) => 1,
                hasCancelled: (d) => d.day == 3,
                onSelect: (_) {},
                otherLabel: 'Google',
              ),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('metricas de Inicio sin desbordes con letra 1.3', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeMetricsRow(
              metrics: [
                HomeMetric(
                  icon: Icons.calendar_today,
                  label: 'Días contigo este mes',
                  value: '14',
                  detail: 'este mes',
                  onTap: () {},
                ),
                HomeMetric(
                  icon: Icons.receipt_long,
                  label: 'Gastos pendientes',
                  value: '2',
                  detail: '\$1,275 a favor',
                  onTap: () {},
                ),
                HomeMetric(
                  icon: Icons.chat_bubble_outline,
                  label: 'Mensajes sin leer',
                  value: '0',
                  detail: 'Al día',
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}

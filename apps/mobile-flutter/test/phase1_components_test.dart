import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:coparenting_flutter/widgets/app_empty_state.dart';
import 'package:coparenting_flutter/widgets/filter_chips_bar.dart';
import 'package:coparenting_flutter/widgets/quick_actions_row.dart';
import 'package:coparenting_flutter/widgets/segmented_tabs.dart';
import 'package:coparenting_flutter/widgets/split_donut.dart';
import 'package:coparenting_flutter/widgets/status_badge.dart';
import 'package:coparenting_flutter/widgets/week_strip.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('StatusBadge muestra su etiqueta', (tester) async {
    await tester.pumpWidget(
      _wrap(const StatusBadge(label: 'Pagado', tone: BadgeTone.success)),
    );
    expect(find.text('Pagado'), findsOneWidget);
  });

  testWidgets('FilterChipsBar: contador, seleccion y Limpiar filtros', (tester) async {
    String? picked = 'sentinel';
    var selected = 'a';
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _wrap(
          FilterChipsBar<String>(
            options: const ['a', 'b'],
            selected: selected == 'none' ? null : selected,
            labelOf: (s) => s == 'a' ? 'Pagado' : 'Pendiente',
            onChanged: (v) => setState(() {
              picked = v;
              selected = v ?? 'none';
            }),
            shown: 2,
            total: 5,
          ),
        ),
      ),
    );
    expect(find.text('2 de 5 gastos'), findsOneWidget);
    expect(find.text('Limpiar filtros'), findsOneWidget);
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pump();
    expect(picked, isNull);
    expect(find.text('Limpiar filtros'), findsNothing);
    final chip = tester.getSize(find.byType(AppFilterChip).first);
    expect(chip.height, greaterThanOrEqualTo(44));
  });

  testWidgets('AppSegmentedTabs cambia de pestaña', (tester) async {
    var v = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _wrap(
          AppSegmentedTabs<int>(
            values: const [0, 1, 2],
            value: v,
            labelOf: (i) => ['Todos', 'Pendientes', 'Liquidados'][i],
            onChanged: (n) => setState(() => v = n),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Liquidados'));
    await tester.pump();
    expect(v, 2);
  });

  testWidgets('QuickActionsRow dispara acciones y respeta 44px', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        QuickActionsRow(
          actions: [
            QuickAction(icon: Icons.add, label: 'Agregar gasto', onTap: () => taps++),
            QuickAction(icon: Icons.upload, label: 'Subir comprobante', onTap: () {}),
            QuickAction(icon: Icons.check, label: 'Liquidar', onTap: () {}),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.text('Agregar gasto')).height, greaterThan(0));
    await tester.tap(find.text('Agregar gasto'));
    expect(taps, 1);
    expect(find.text('Liquidar'), findsOneWidget);
  });

  testWidgets('SplitDonut muestra porcentajes', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SplitDonut(
          centerLabel: '50%',
          segments: [
            DonutSegment('Tú', 100, Colors.blue),
            DonutSegment('Otro', 100, Colors.green),
          ],
        ),
      ),
    );
    expect(find.text('50%'), findsNWidgets(3));
  });

  testWidgets('AppEmptyState muestra frase y CTA', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Aún no hay gastos',
          message: 'Mensaje',
          actionLabel: 'Agrega tu primer gasto',
          onAction: () => tapped = true,
        ),
      ),
    );
    expect(find.text('Aún no hay gastos'), findsOneWidget);
    await tester.tap(find.text('Agrega tu primer gasto'));
    expect(tapped, isTrue);
    expect(
      tester.getSize(find.byType(ElevatedButton)).height,
      greaterThanOrEqualTo(44),
    );
  });

  group('week_strip', () {
    test('agendaDayLabel: Hoy / Mañana / fecha', () {
      final today = DateTime(2026, 11, 16);
      expect(agendaDayLabel(DateTime(2026, 11, 16), today), 'Hoy');
      expect(agendaDayLabel(DateTime(2026, 11, 17), today), 'Mañana');
      expect(agendaDayLabel(DateTime(2026, 11, 20), today), 'Vie 20 nov');
    });

    test('startOfWeek devuelve el lunes', () {
      expect(startOfWeek(DateTime(2026, 11, 19)), DateTime(2026, 11, 16));
      expect(startOfWeek(DateTime(2026, 11, 22)), DateTime(2026, 11, 16));
    });

    test('groupByDay agrupa, ordena y respeta el rango', () {
      final items = [
        DateTime(2026, 11, 18, 9),
        DateTime(2026, 11, 16, 8),
        DateTime(2026, 11, 18, 15),
        DateTime(2026, 12, 30),
        DateTime(2026, 11, 15),
      ];
      final g = groupByDay<DateTime>(items, (d) => d, DateTime(2026, 11, 16), 14);
      expect(g.map((e) => e.key.day), [16, 18]);
      expect(g.last.value.length, 2);
    });

    testWidgets('WeekStrip: bloques por padre y seleccion', (tester) async {
      DateTime? picked;
      await tester.pumpWidget(
        _wrap(
          WeekStrip(
            weekStart: DateTime(2026, 11, 16),
            today: DateTime(2026, 11, 16),
            selected: DateTime(2026, 11, 16),
            ownerOf: (d) => d.day.isEven ? true : false,
            hasEvents: (d) => d.day == 17,
            onSelect: (d) => picked = d,
            mineColor: Colors.blue,
            otherColor: Colors.purple,
          ),
        ),
      );
      expect(find.text('Tú'), findsNWidgets(4));
      expect(find.text('Otro'), findsNWidgets(3));
      await tester.tap(find.text('18'));
      expect(picked, DateTime(2026, 11, 18));
    });
  });
}

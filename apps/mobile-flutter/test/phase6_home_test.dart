import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/widgets/home_cards.dart';

Map<String, dynamic> weeks() => {
  'status': 'active',
  'arrangement_type': 'alternating_weeks',
  'config': {
    'parent_a_user_id': 'A',
    'parent_b_user_id': 'B',
    'reference_date': '2026-11-09', // lunes: semana de A
  },
};

void main() {
  test('semanas alternas: tramo, desde y entrega', () {
    final run = currentCustodyRun(weeks(), DateTime(2026, 11, 12, 10));
    expect(run!.holderId, 'A');
    expect(run.since, DateTime(2026, 11, 9));
    expect(run.handoffDay, DateTime(2026, 11, 16));
    expect(run.nextHolderId, 'B');
  });

  test('dias del mes con custodia propia', () {
    final r = custodyDaysThisMonth(weeks(), 'A', DateTime(2026, 11, 16));
    // 1 nov (dom) A; 2-8 B; 9-15 A (7 dias); 16 B.
    expect(r!.assigned, 16);
    expect(r.mine, 8);
  });

  test('5_2_2_5 y fixed_days', () {
    final cyc = {
      'status': 'active',
      'arrangement_type': '5_2_2_5',
      'config': {
        'parent_a_user_id': 'A',
        'parent_b_user_id': 'B',
        'reference_date': '2026-11-01',
      },
    };
    expect(custodyHolderOn(cyc, DateTime(2026, 11, 5)), 'A');
    expect(custodyHolderOn(cyc, DateTime(2026, 11, 6)), 'B');
    expect(custodyHolderOn(cyc, DateTime(2026, 11, 8)), 'A');
    expect(custodyHolderOn(cyc, DateTime(2026, 11, 10)), 'B');

    final fixed = {
      'status': 'active',
      'arrangement_type': 'fixed_days',
      'config': {
        'parent_a_user_id': 'A',
        'parent_b_user_id': 'B',
        'parent_a_days': [1, 2, 3],
        'parent_b_days': [5],
      },
    };
    expect(custodyHolderOn(fixed, DateTime(2026, 11, 16)), 'A'); // lunes
    expect(custodyHolderOn(fixed, DateTime(2026, 11, 18)), 'A');
    expect(custodyHolderOn(fixed, DateTime(2026, 11, 19)), isNull); // jueves
    expect(custodyHolderOn(fixed, DateTime(2026, 11, 20)), 'B');
  });

  test('flexible, pendiente o nulo: sin turno', () {
    expect(custodyHolderOn(null, DateTime(2026, 11, 16)), isNull);
    expect(
      custodyHolderOn({
        'status': 'active',
        'arrangement_type': 'flexible',
        'config': {},
      }, DateTime(2026, 11, 16)),
      isNull,
    );
    expect(
      custodyHolderOn({...weeks(), 'status': 'pending'}, DateTime(2026, 11, 12)),
      isNull,
    );
    expect(custodyDaysThisMonth(null, 'A', DateTime(2026, 11, 16)), isNull);
  });

  test('hitos: eventos, entrega y gasto con fecha limite, ordenados', () {
    final now = DateTime(2026, 11, 12);
    final run = currentCustodyRun(weeks(), now);
    final ms = upcomingMilestones(
      events: [
        {'title': 'Junta escolar', 'eventDate': '2026-11-14T16:00:00'},
        {'title': 'Lejano', 'eventDate': '2026-12-30T10:00:00'},
        {'title': 'Pasado', 'eventDate': '2026-11-01T10:00:00'},
      ],
      expenses: [
        {
          'description': 'Uniformes',
          'status': 'pending',
          'amountMXN': '500',
          'dueDate': '2026-11-13',
        },
        {
          'description': 'Pagado',
          'status': 'settled',
          'dueDate': '2026-11-13',
        },
      ],
      run: run,
      nameOf: (id) => id == 'B' ? 'Beto' : 'Ana',
      now: now,
    );
    expect(ms.map((m) => m.title).toList(), [
      'Vence: Uniformes',
      'Junta escolar',
      'Entrega a Beto',
    ]);
  });

  test('etiquetas relativas', () {
    final now = DateTime(2026, 11, 16, 9);
    expect(relativeDayLabel(DateTime(2026, 11, 16), now), 'hoy');
    expect(relativeDayLabel(DateTime(2026, 11, 17), now), 'mañana');
    expect(relativeDayLabel(DateTime(2026, 11, 19), now), 'jue 19 nov');
  });

  testWidgets('tarjetas: textos reales y toque >= 44', (tester) async {
    final now = DateTime(2026, 11, 12, 10);
    final run = currentCustodyRun(weeks(), now);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              HomePriorityCard(
                run: run,
                nameOf: (id) => id == 'A' ? 'Tú' : 'Beto',
                myUserId: 'A',
                childrenLabel: 'Custodia de Mateo',
                flexibleOrNoTurn: false,
                now: now,
                onTap: () => taps++,
              ),
              HomeMetricsRow(
                metrics: [
                  HomeMetric(
                    icon: Icons.event,
                    label: 'Días contigo',
                    value: '7 de 12',
                    detail: 'hasta hoy',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Hoy están contigo'), findsOneWidget);
    expect(find.textContaining('Próxima entrega'), findsOneWidget);
    expect(find.text('7 de 12'), findsOneWidget);
    expect(tester.getSize(find.byType(HomePriorityCard)).height, greaterThanOrEqualTo(44));
    await tester.tap(find.byType(HomePriorityCard));
    expect(taps, 1);
  });
}


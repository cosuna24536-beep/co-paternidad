import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/widgets/custody_month_grid.dart';

Map<String, dynamic> arr(String type, Map<String, dynamic> cfg) => {
      'status': 'active',
      'arrangement_type': type,
      'config': {'parent_a_user_id': 'A', 'parent_b_user_id': 'B', ...cfg},
    };

/// Cadena A/B de [n] dias desde [from].
String seq(Map<String, dynamic> a, DateTime from, int n) => [
      for (var i = 0; i < n; i++)
        parentAHasDay(a, DateTime(from.year, from.month, from.day + i)) == true ? 'A' : 'B',
    ].join();

void main() {
  final ref = DateTime(2026, 11, 2); // lunes

  group('patrones', () {
    test('cada plantilla suma 14 dias y reparte como su nombre', () {
      String of(String id) =>
          templateById(id)!.cycle!.map((c) => c ? 'A' : 'B').join();
      expect(of('2_2_3'), 'AABBAAABBAABBB');
      expect(of('3_4_4_3'), 'AAABBBBAAAABBB');
      expect(of('5_2_2_5'), 'AAAAABBAABBBBB');
      expect(of('alternating_weeks'), 'AAAAAAABBBBBBB');
      expect(of('eow'), 'AAABBBBBBBBBBB');
      for (final t in custodyTemplates.where((t) => t.cycle != null)) {
        expect(t.cycle!.length, 14, reason: t.id);
      }
    });

    test('2-2-3 guardado como custom con ciclo se calcula igual que la plantilla', () {
      final cfg = configForTemplate(templateById('2_2_3')!,
          userId: 'A', reference: ref);
      expect(cfg['cycle'], hasLength(14));
      final a = arr('custom', cfg);
      expect(seq(a, ref, 14), 'AABBAAABBAABBB');
      // se repite cada 14 dias
      expect(seq(a, ref.add(const Duration(days: 14)), 14), 'AABBAAABBAABBB');
      // y hacia atras
      expect(seq(a, ref.subtract(const Duration(days: 14)), 14), 'AABBAAABBAABBB');
    });

    test('3-4-4-3 y fines de semana alternos', () {
      final a = arr('custom',
          configForTemplate(templateById('3_4_4_3')!, userId: 'A', reference: ref));
      expect(seq(a, ref, 14), 'AAABBBBAAAABBB');
      // EOW: viernes 2026-11-06 como referencia
      final eow = arr('custom',
          configForTemplate(templateById('eow')!, userId: 'A', reference: DateTime(2026, 11, 6)));
      final fri = DateTime(2026, 11, 6);
      expect(seq(eow, fri, 14), 'AAABBBBBBBBBBB');
      // dos semanas despues vuelve el fin de semana
      expect(parentAHasDay(eow, DateTime(2026, 11, 20)), true);
      expect(parentAHasDay(eow, DateTime(2026, 11, 13)), false);
    });

    test('regimenes del servidor siguen igual', () {
      final w = arr('alternating_weeks', {'reference_date': '2026-11-02'});
      expect(seq(w, ref, 14), 'AAAAAAABBBBBBB');
      final f = arr('5_2_2_5', {'reference_date': '2026-11-02'});
      expect(seq(f, ref, 14), 'AAAAABBAABBBBB');
      final d = arr('fixed_days', {
        'parent_a_days': [1, 2, 3],
        'parent_b_days': [4, 5, 6, 7],
      });
      expect(seq(d, ref, 7), 'AAABBBB');
    });

    test('custom sin ciclo, flexible o inactivo no marcan turnos', () {
      expect(parentAHasDay(arr('custom', {'description': 'x'}), ref), isNull);
      expect(parentAHasDay(arr('flexible', {}), ref), isNull);
      expect(
          parentAHasDay({...arr('alternating_weeks', {'reference_date': '2026-11-02'}), 'status': 'pending'}, ref),
          isNull);
    });

    test('Inicio (custodyHolderOn) entiende el ciclo custom', () {
      final a = arr('custom',
          configForTemplate(templateById('2_2_3')!, userId: 'A', reference: ref));
      expect(custodyHolderOn(a, ref), 'A');
      expect(custodyHolderOn(a, ref.add(const Duration(days: 2))), 'B');
    });

    test('etiqueta del regimen', () {
      final a = arr('custom',
          configForTemplate(templateById('2_2_3')!, userId: 'A', reference: ref));
      expect(arrangementLabel(a), '2-2-3');
      expect(arrangementLabel(arr('alternating_weeks', {})), 'Semana con cada uno');
      expect(arrangementLabel(null), 'Sin régimen');
    });
  });

  group('pernoctas', () {
    final weeks = arr('alternating_weeks', {'reference_date': '2026-11-02'});

    test('noviembre 2026 semanas alternas desde el 2: suma 30 y porcentajes 100', () {
      final r = CustodyResolver(arrangement: weeks, myUserId: 'A');
      final s = monthOvernights(r, DateTime(2026, 11));
      expect(s.total, 30);
      expect(s.unassigned, 0);
      // 1 nov (domingo) cae en la semana previa: B. Luego A 2-8, B 9-15, A 16-22, B 23-29, A 30
      expect(s.mine, 7 + 7 + 1);
      expect(s.other, 30 - 15);
      expect(s.minePct + s.otherPct, 100);
      expect(s.minePct, 50);
    });

    test('desde la otra cuenta se invierte', () {
      final r = CustodyResolver(arrangement: weeks, myUserId: 'B');
      final s = monthOvernights(r, DateTime(2026, 11));
      expect(s.mine, 15);
      expect(s.other, 15);
    });

    test('festivo anula el horario y un intercambio aceptado voltea el dia', () {
      final r = CustodyResolver(
        arrangement: weeks,
        myUserId: 'A',
        holidays: [
          {'start_date': '2026-11-03', 'end_date': '2026-11-04', 'assigned_to': 'parentB', 'name': 'Puente'},
        ],
        swaps: [
          {'status': 'accepted', 'original_date': '2026-11-05', 'proposed_date': '2026-11-10'},
          {'status': 'pending', 'original_date': '2026-11-06', 'proposed_date': null},
        ],
      );
      expect(r.ownerOn(DateTime(2026, 11, 2)), DayOwner.me);
      expect(r.ownerOn(DateTime(2026, 11, 3)), DayOwner.other); // festivo
      expect(r.holidayOn(DateTime(2026, 11, 4))!['name'], 'Puente');
      expect(r.ownerOn(DateTime(2026, 11, 5)), DayOwner.other); // era mio, cedido
      expect(r.ownerOn(DateTime(2026, 11, 6)), DayOwner.me); // pendiente no cuenta
      expect(r.ownerOn(DateTime(2026, 11, 10)), DayOwner.me); // era del otro, recibido
    });

    test('sin regimen no hay noches que contar', () {
      final s = monthOvernights(
          const CustodyResolver(arrangement: null, myUserId: 'A'), DateTime(2026, 11));
      expect(s.assigned, 0);
      expect(s.unassigned, 30);
      expect(s.minePct, 0);
    });
  });

  group('eventos', () {
    final base = {
      'id': 'e1',
      'title': 'Pediatra',
      'date': '2026-11-02',
      'childId': 'c1',
      'status': 'confirmed',
    };

    test('repeticion semanal, quincenal y mensual', () {
      final w = {...base, 'recurrence': 'weekly'};
      expect(occurrencesOf(w, DateTime(2026, 11, 1), DateTime(2026, 11, 30)).map((d) => d.day),
          [2, 9, 16, 23, 30]);
      final b = {...base, 'recurrence': 'biweekly'};
      expect(occurrencesOf(b, DateTime(2026, 11, 1), DateTime(2026, 11, 30)).map((d) => d.day),
          [2, 16, 30]);
      final m = {...base, 'date': '2026-01-31', 'recurrence': 'monthly'};
      // febrero no tiene 31: se omite
      expect(occurrencesOf(m, DateTime(2026, 1, 1), DateTime(2026, 3, 31)).map((d) => '${d.month}-${d.day}'),
          ['1-31', '3-31']);
    });

    test('evento unico solo aparece su dia; antes de empezar no se repite', () {
      expect(eventsOnDay([base], DateTime(2026, 11, 2)), hasLength(1));
      expect(eventsOnDay([base], DateTime(2026, 11, 3)), isEmpty);
      final w = {...base, 'recurrence': 'weekly'};
      expect(eventsOnDay([w], DateTime(2026, 10, 26)), isEmpty);
      expect(eventsOnDay([w], DateTime(2026, 11, 16)), hasLength(1));
    });

    test('cancelados no salen en el dia y van a la lista de eliminados', () {
      final c = {...base, 'status': 'cancelled', 'cancelReason': 'Se enfermo'};
      expect(eventsOnDay([c], DateTime(2026, 11, 2)), isEmpty);
      expect(cancelledEvents([base, c]), hasLength(1));
      expect(isEventCancelled(c), true);
    });

    test('filtro por hijo', () {
      final o = {...base, 'id': 'e2', 'childId': 'c2'};
      expect(eventsForChild([base, o], 'c2'), [o]);
      expect(eventsForChild([base, o], null), hasLength(2));
    });

    test('fecha limite de solicitud', () {
      expect(swapDeadline({'expires_at': '2026-11-20T18:00:00Z'}), isNotNull);
      expect(swapDeadline({}), isNull);
    });
  });

  group('widgets', () {
    testWidgets('mes legible a 360 dp: 3 senales, sin desbordes y toque >= 44', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final weeks = arr('alternating_weeks', {'reference_date': '2026-11-02'});
      final r = CustodyResolver(arrangement: weeks, myUserId: 'A');
      DateTime? tapped;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CustodyMonthGrid(
              month: DateTime(2026, 11),
              today: DateTime(2026, 11, 16),
              selected: DateTime(2026, 11, 18),
              ownerOf: r.ownerOn,
              isHoliday: (d) => d.day == 25,
              eventCount: (d) => d.day == 18 ? 1 : 0,
              hasCancelled: (d) => d.day == 20,
              otherLabel: 'Ana',
              onSelect: (d) => tapped = d,
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      // 3 senales: fondo (relleno = Tu, rayado = otro), punto y anillo de hoy;
      // el fondo rayado no depende solo del color.
      expect(find.byKey(const Key('cell-bg-mine-2')), findsWidgets);
      expect(find.byKey(const Key('cell-bg-other-9')), findsWidgets);
      expect(find.byKey(const Key('cell-today-ring-16')), findsOneWidget);
      expect(find.byKey(const Key('cell-dot-18')), findsOneWidget);
      // Toque minimo 44 dp
      final size = tester.getSize(find.byType(InkWell).first);
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
      await tester.tap(find.text('10'));
      expect(tapped, DateTime(2026, 11, 10));
    });

    testWidgets('resumen de pernoctas muestra n y por ciento', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: OvernightSummaryCard(summary: OvernightSummary(15, 15, 0), otherLabel: 'Ana')),
      ));
      expect(find.text('Noches contigo'), findsOneWidget);
      expect(find.text('Noches con Ana'), findsOneWidget);
      expect(find.text('15 (50%)'), findsNWidgets(2));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';

const me = 'user-me';
const other = 'user-other';

Map<String, dynamic> arr({String parentA = me, Map<String, dynamic>? childPatterns}) => {
      'status': 'active',
      'arrangement_type': 'alternating_weeks',
      'config': {
        'reference_date': '2026-11-02',
        'parent_a_user_id': parentA,
        'child_patterns': ?childPatterns,
      },
    };

// Sofi: ciclo propio de 14 dias desde el mismo lunes (1 = progenitor A).
final sofiPattern = {
  'arrangement_type': 'custom',
  'cycle': [1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0],
  'reference_date': '2026-11-02',
};

void main() {
  group('Ajuste 4: custodia por hijo', () {
    final a = arr(childPatterns: {'sofi': sofiPattern});
    CustodyResolver r(String? child) =>
        CustodyResolver(arrangement: a, myUserId: me, childId: child, childIds: const ['leo', 'sofi']);

    test('cada hijo usa su propio patron (4 nov: Leo conmigo, Sofi con el otro)', () {
      final day = DateTime(2026, 11, 4);
      expect(r('leo').ownerOn(day), DayOwner.me);
      expect(r('sofi').ownerOn(day), DayOwner.other);
    });

    test('Todos: conmigo si al menos un hijo esta conmigo', () {
      expect(r(null).ownerOn(DateTime(2026, 11, 4)), DayOwner.me);
      // 9 nov: Leo (semana 2) y Sofi (indice 7 = 0) con el otro
      expect(r(null).ownerOn(DateTime(2026, 11, 9)), DayOwner.other);
    });

    test('el resumen de noches se calcula por hijo', () {
      final leo = monthOvernights(r('leo'), DateTime(2026, 11));
      final sofi = monthOvernights(r('sofi'), DateTime(2026, 11));
      expect(leo.assigned, 30);
      expect(sofi.assigned, 30);
      // los dias propios de cada uno no coinciden aunque el total pueda empatar
      final differ = [
        for (var d = 1; d <= 30; d++)
          if (r('leo').ownerOn(DateTime(2026, 11, d)) != r('sofi').ownerOn(DateTime(2026, 11, d))) d
      ];
      expect(differ, isNotEmpty);
    });

    test('sin child_patterns todos los hijos siguen el regimen familiar', () {
      final plain = arr();
      final x = CustodyResolver(arrangement: plain, myUserId: me, childId: 'sofi', childIds: const ['leo', 'sofi']);
      final y = CustodyResolver(arrangement: plain, myUserId: me, childId: 'leo', childIds: const ['leo', 'sofi']);
      for (var d = 1; d <= 30; d++) {
        expect(x.ownerOn(DateTime(2026, 11, d)), y.ownerOn(DateTime(2026, 11, d)));
      }
    });

    test('configWithChildPattern conserva el resto y childPatternForTemplate arma ciclo', () {
      final cfg = configWithChildPattern(
        {'reference_date': '2026-11-02', 'parent_a_user_id': me},
        'sofi',
        childPatternForTemplate(templateById('2_2_3')!, reference: DateTime(2026, 11, 2)),
      );
      expect(cfg['parent_a_user_id'], me);
      final p = (cfg['child_patterns'] as Map)['sofi'] as Map;
      expect(p['arrangement_type'], 'custom');
      expect((p['cycle'] as List).length, 14);
      expect(p['reference_date'], '2026-11-02');
      expect(hasChildPatterns({'config': cfg}), isTrue);
    });

    test('dias fijos de un hijo se vuelven ciclo semanal desde un lunes', () {
      final p = childPatternForTemplate(templateById('fixed_days')!, reference: DateTime(2026, 11, 2), aDays: [1, 2, 3]);
      expect(p['cycle'], [1, 1, 1, 0, 0, 0, 0]);
      final a2 = arr(childPatterns: {'leo': p});
      final rr = CustodyResolver(arrangement: a2, myUserId: me, childId: 'leo');
      expect(rr.ownerOn(DateTime(2026, 11, 3)), DayOwner.me); // martes
      expect(rr.ownerOn(DateTime(2026, 11, 6)), DayOwner.other); // viernes
    });
  });

  group('Ajuste 3: festivos al padre real', () {
    Map<String, dynamic> hol(String to, {String start = '2026-12-25'}) =>
        {'name': 'Navidad', 'start_date': start, 'end_date': start, 'assigned_to': to};

    test('por nombre: es mio solo si es mi id, sin importar quien lo vea', () {
      final a = arr();
      expect(holidayIsMine(hol('user:$me'), arrangement: a, myUserId: me), isTrue);
      expect(holidayIsMine(hol('user:$other'), arrangement: a, myUserId: me), isFalse);
      expect(holidayIsMine(hol('user:$other'), arrangement: a, myUserId: other), isTrue);
    });

    test('parentA es el progenitor A real, no quien lo ve', () {
      final a = arr(parentA: other);
      expect(holidayIsMine(hol('parentA'), arrangement: a, myUserId: me), isFalse);
      expect(holidayIsMine(hol('parentA'), arrangement: a, myUserId: other), isTrue);
    });

    test('regla por anio: cambia sola al cambiar el anio', () {
      final a = arr(parentA: me);
      expect(holidayIsMine(hol('even_a_odd_b', start: '2026-12-25'), arrangement: a, myUserId: me), isTrue);
      expect(holidayIsMine(hol('even_a_odd_b', start: '2027-12-25'), arrangement: a, myUserId: me), isFalse);
      expect(holidayIsMine(hol('even_b_odd_a', start: '2026-12-25'), arrangement: a, myUserId: me), isFalse);
    });

    test('el resolver pinta el festivo con el padre real y la etiqueta lleva su nombre', () {
      final a = arr(parentA: other);
      final h = hol('parentA', start: '2026-11-04');
      final res = CustodyResolver(arrangement: a, myUserId: me, holidays: [h]);
      expect(res.ownerOn(DateTime(2026, 11, 4)), DayOwner.other);
      expect(
        holidayAssignmentLabel(h, arrangement: a, myUserId: me, myName: 'Ana', otherName: 'Beto'),
        'Beto',
      );
      expect(
        holidayAssignmentLabel(hol('even_a_odd_b'), arrangement: a, myUserId: me, myName: 'Ana', otherName: 'Beto'),
        'Años pares: Beto / impares: Ana',
      );
      expect(
        holidayAssignmentLabel(hol('user:$me'), arrangement: a, myUserId: me, myName: 'Ana', otherName: 'Beto'),
        'Ana',
      );
    });
  });

  group('Ajuste 2: cancelar solo un dia de una serie', () {
    final weekly = {
      'id': 'e1',
      'title': 'Futbol',
      'date': '2026-11-02',
      'recurrence': 'weekly',
      'status': 'scheduled',
      'recurrenceExceptions': ['2026-11-09'],
    };

    test('la fecha excepcion no aparece y el resto de la serie sigue igual', () {
      final occ = occurrencesOf(weekly, DateTime(2026, 11, 1), DateTime(2026, 11, 30));
      expect(occ.map(ymd), ['2026-11-02', '2026-11-16', '2026-11-23', '2026-11-30']);
    });

    test('eventsOnDay respeta la excepcion; la serie sigue viva otros dias', () {
      expect(eventsOnDay([weekly], DateTime(2026, 11, 9)), isEmpty);
      expect(eventsOnDay([weekly], DateTime(2026, 11, 16)), hasLength(1));
    });

    test('sin excepciones se comporta como antes', () {
      final e = {...weekly}..remove('recurrenceExceptions');
      expect(occurrencesOf(e, DateTime(2026, 11, 1), DateTime(2026, 11, 30)), hasLength(5));
    });

    test('recurrenceExceptions lee la lista', () {
      expect(recurrenceExceptions(weekly), {'2026-11-09'});
      expect(recurrenceExceptions({}), isEmpty);
    });
  });
}

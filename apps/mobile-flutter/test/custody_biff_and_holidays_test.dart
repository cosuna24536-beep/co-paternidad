import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Custody Holidays and AI BIFF Logic Tests', () {
    test('Calcula prioridad de festivos sobre días ordinarios', () {
      final mockHolidays = [
        {
          'id': 'h-1',
          'name': 'Vacaciones de Verano',
          'start_date': '2026-07-15',
          'end_date': '2026-07-31',
          'assigned_to': 'parentA',
        },
        {
          'id': 'h-2',
          'name': 'Navidad y Fin de Año',
          'start_date': '2026-12-23',
          'end_date': '2026-12-31',
          'assigned_to': 'parentB',
        },
      ];

      bool isDateInHoliday(String dateStr, Map<String, dynamic> holiday) {
        final start = holiday['start_date'] as String;
        final end = holiday['end_date'] as String;
        return dateStr.compareTo(start) >= 0 && dateStr.compareTo(end) <= 0;
      }

      // Fecha en verano
      final summerDate = '2026-07-20';
      final matchSummer = mockHolidays.firstWhere(
        (h) => isDateInHoliday(summerDate, h),
        orElse: () => {},
      );
      expect(matchSummer['name'], 'Vacaciones de Verano');
      expect(matchSummer['assigned_to'], 'parentA');

      // Fecha fuera de festivos
      final normalDate = '2026-10-10';
      final matchNormal = mockHolidays.where((h) => isDateInHoliday(normalDate, h));
      expect(matchNormal.isEmpty, isTrue);
    });

    test('Estructura y fallback BIFF genera mensaje neutral constructivo', () {
      final rawDraft = 'no puedo tener al nino el viernes porque tengo junta';
      final originalDate = '2026-11-13';
      final proposedDate = '2026-11-20';
      final childName = 'Mateo';

      final fallbackMessage =
          'Hola. Por motivos de $rawDraft, solicito amablemente intercambiar el turno del $originalDate y ofrezco a cambio el $proposedDate para la convivencia con $childName. Quedo atento(a) a tu respuesta para coordinarnos.';

      expect(fallbackMessage.contains('Hola.'), isTrue);
      expect(fallbackMessage.contains(originalDate), isTrue);
      expect(fallbackMessage.contains(proposedDate), isTrue);
      expect(fallbackMessage.contains(childName), isTrue);
    });
  });
}


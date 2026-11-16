import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/services/calendar_export_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CalendarExportService Tests', () {
    test('generateIcs genera un archivo válido RFC 5545 con eventos y turnos', () {
      final events = [
        {
          'id': 'evt-1',
          'title': 'Cita Pediatra',
          'description': 'Revisión anual de vacunas',
          'eventDate': '2026-11-20',
          'startTime': '10:00',
          'endTime': '11:00',
        },
        {
          'id': 'evt-2',
          'title': 'Festival Escolar',
          'eventDate': '2026-11-25',
        },
      ];

      final custody = {
        'status': 'active',
        'arrangementType': 'fixed_days',
        'config': {
          'parent_a_days': [1, 2, 3], // Lun, Mar, Mié
        },
      };

      final holidayDay = DateTime.now().add(const Duration(days: 1));
      final holidayStr = holidayDay.toIso8601String().substring(0, 10);
      final holidays = [
        {
          'name': 'Día de la Madre',
          'start_date': holidayStr,
          'end_date': holidayStr,
          'assigned_to': 'parentA',
        }
      ];

      final ics = CalendarExportService.generateIcs(
        events: events,
        custody: custody,
        holidays: holidays,
        monthsAhead: 1,
      );

      // Verificaciones estándar RFC 5545
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('VERSION:2.0'));
      expect(ics, contains('PRODID:-//CoPaternidad MX//Agenda Familiar Android//ES'));
      expect(ics, contains('X-WR-CALNAME:CoPaternidad MX'));

      // Evento con hora
      expect(ics, contains('SUMMARY:Cita Pediatra'));
      expect(ics, contains('DESCRIPTION:Revisión anual de vacunas'));
      expect(ics, contains('DTSTART:20261120T100000'));
      expect(ics, contains('DTEND:20261120T110000'));

      // Evento de todo el día
      expect(ics, contains('SUMMARY:Festival Escolar'));
      expect(ics, contains('DTSTART;VALUE=DATE:20261125'));

      // Festivo
      expect(ics, contains('Festivo: Contigo (Día de la Madre)'));

      // Cierre
      expect(ics, contains('END:VCALENDAR'));
    });

    test('checkStatus detecta neverExported en primera instancia', () async {
      SharedPreferences.setMockInitialValues({});

      final status = await CalendarExportService.checkStatus();
      expect(status.state, CalendarSyncState.neverExported);
    });

    test('checkStatus detecta hasPendingUpdates si hay eventos posteriores a la última extracción', () async {
      final pastDate = DateTime.now().subtract(const Duration(days: 2)).toIso8601String();
      SharedPreferences.setMockInitialValues({
        'cal_export_last_timestamp': pastDate,
        'cal_export_last_count': 5,
      });

      final recentEvent = [
        {
          'id': 'evt-new',
          'title': 'Nuevo intercambio',
          'updatedAt': DateTime.now().toIso8601String(),
        }
      ];

      final status = await CalendarExportService.checkStatus(events: recentEvent);
      expect(status.state, CalendarSyncState.hasPendingUpdates);
      expect(status.lastExportDate, isNotNull);
    });

    test('checkStatus detecta upToDate si no hay cambios recientes', () async {
      final futureDate = DateTime.now().add(const Duration(hours: 1)).toIso8601String();
      SharedPreferences.setMockInitialValues({
        'cal_export_last_timestamp': futureDate,
        'cal_export_last_count': 5,
      });

      final oldEvents = [
        {
          'id': 'evt-old',
          'title': 'Evento pasado',
          'updatedAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        }
      ];

      final status = await CalendarExportService.checkStatus(events: oldEvents);
      expect(status.state, CalendarSyncState.upToDate);
    });
  });
}


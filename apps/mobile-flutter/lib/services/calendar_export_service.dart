import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'family_service.dart';
import 'haptic_feedback_service.dart';

enum CalendarSyncState {
  neverExported,
  hasPendingUpdates,
  upToDate,
}

class CalendarExportStatus {
  final CalendarSyncState state;
  final DateTime? lastExportDate;
  final int exportedEventsCount;

  const CalendarExportStatus({
    required this.state,
    this.lastExportDate,
    this.exportedEventsCount = 0,
  });
}

class CalendarExportService {
  static const String _prefLastExportTime = 'cal_export_last_timestamp';
  static const String _prefLastExportCount = 'cal_export_last_count';

  /// Revisa el estado de la última extracción del calendario en Android.
  static Future<CalendarExportStatus> checkStatus({
    List<dynamic>? events,
    List<dynamic>? swaps,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lastTimeStr = prefs.getString(_prefLastExportTime);
    final lastCount = prefs.getInt(_prefLastExportCount) ?? 0;

    if (lastTimeStr == null) {
      return const CalendarExportStatus(
        state: CalendarSyncState.neverExported,
      );
    }

    final lastDate = DateTime.tryParse(lastTimeStr);
    if (lastDate == null) {
      return const CalendarExportStatus(
        state: CalendarSyncState.neverExported,
      );
    }

    // Verificar si algún evento o swap fue creado o modificado después de la última extracción
    bool hasUpdates = false;

    if (events != null) {
      for (final e in events) {
        final updateStr = e['updatedAt'] ?? e['updated_at'] ?? e['createdAt'] ?? e['created_at'];
        if (updateStr != null) {
          final updDate = DateTime.tryParse(updateStr.toString());
          if (updDate != null && updDate.isAfter(lastDate)) {
            hasUpdates = true;
            break;
          }
        }
      }
    }

    if (!hasUpdates && swaps != null) {
      for (final s in swaps) {
        final updateStr = s['updatedAt'] ?? s['updated_at'] ?? s['createdAt'] ?? s['created_at'];
        if (updateStr != null) {
          final updDate = DateTime.tryParse(updateStr.toString());
          if (updDate != null && updDate.isAfter(lastDate)) {
            hasUpdates = true;
            break;
          }
        }
      }
    }

    return CalendarExportStatus(
      state: hasUpdates ? CalendarSyncState.hasPendingUpdates : CalendarSyncState.upToDate,
      lastExportDate: lastDate,
      exportedEventsCount: lastCount,
    );
  }

  /// Genera el contenido del archivo .ics estándar RFC 5545 para Android
  static String generateIcs({
    required List<dynamic> events,
    Map<String, dynamic>? custody,
    List<Map<String, dynamic>> holidays = const [],
    int monthsAhead = 3,
  }) {
    final now = DateTime.now();
    final buffer = StringBuffer();

    // Cabecera estándar iCalendar
    buffer.writeln('BEGIN:VCALENDAR');
    buffer.writeln('VERSION:2.0');
    buffer.writeln('PRODID:-//CoPaternidad MX//Agenda Familiar Android//ES');
    buffer.writeln('CALSCALE:GREGORIAN');
    buffer.writeln('METHOD:PUBLISH');
    buffer.writeln('X-WR-CALNAME:CoPaternidad MX');
    buffer.writeln('X-WR-CALDESC:Turnos de custodia y eventos de CoPaternidad MX');
    buffer.writeln('X-WR-TIMEZONE:America/Mexico_City');

    final dtStamp = _formatUtcDateTime(now);

    // 1. Agregar eventos específicos (citas médicas, actividades, etc.)
    for (final e in events) {
      final dateStr = (e['eventDate'] ?? e['date']) as String?;
      if (dateStr == null) continue;
      final date = DateTime.tryParse(dateStr);
      if (date == null) continue;

      final title = _escapeText((e['title'] ?? 'Evento Familiar').toString());
      final desc = _escapeText((e['description'] ?? '').toString());
      final id = e['id']?.toString() ?? '${date.millisecondsSinceEpoch}';

      final startTimeStr = e['startTime'] as String?;
      final endTimeStr = e['endTime'] as String?;

      buffer.writeln('BEGIN:VEVENT');
      buffer.writeln('UID:evt-$id@coparenting.mx');
      buffer.writeln('DTSTAMP:$dtStamp');

      if (startTimeStr != null && startTimeStr.contains(':')) {
        // Evento con horario
        final parts = startTimeStr.split(':');
        final startDt = DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
        DateTime endDt = startDt.add(const Duration(hours: 1));
        if (endTimeStr != null && endTimeStr.contains(':')) {
          final endParts = endTimeStr.split(':');
          endDt = DateTime(date.year, date.month, date.day, int.parse(endParts[0]), int.parse(endParts[1]));
        }
        buffer.writeln('DTSTART:${_formatLocalDateTime(startDt)}');
        buffer.writeln('DTEND:${_formatLocalDateTime(endDt)}');
      } else {
        // Evento de día completo
        buffer.writeln('DTSTART;VALUE=DATE:${_formatDateOnly(date)}');
        buffer.writeln('DTEND;VALUE=DATE:${_formatDateOnly(date.add(const Duration(days: 1)))}');
      }

      buffer.writeln('SUMMARY:$title');
      if (desc.isNotEmpty) {
        buffer.writeln('DESCRIPTION:$desc');
      }
      buffer.writeln('STATUS:CONFIRMED');
      buffer.writeln('END:VEVENT');
    }

    // 2. Generar bloques de turnos de custodia de los próximos meses
    if (custody != null && custody['status'] == 'active') {
      final endDate = DateTime(now.year, now.month + monthsAhead, 1);
      DateTime cursor = DateTime(now.year, now.month, now.day);

      String? currentTurn;
      String? currentDesc;
      DateTime? blockStart;

      while (cursor.isBefore(endDate)) {
        final holiday = _getHolidayForDay(cursor, holidays);
        String turn;
        String labelDesc;

        if (holiday != null) {
          final name = holiday['name'] ?? 'Período Festivo';
          final assignedTo = holiday['assigned_to'] as String? ?? 'parentA';
          final isMe = assignedTo == 'parentA'; // Simplificado
          turn = isMe ? 'Festivo: Contigo ($name)' : 'Festivo: Co-progenitor ($name)';
          labelDesc = 'Período especial: $name';
        } else {
          final isMe = _isParentADay(cursor, custody);
          if (isMe == null) {
            turn = 'Acuerdo Libre';
            labelDesc = 'Día con acuerdo libre';
          } else {
            turn = isMe ? 'Custodia: Contigo' : 'Custodia: Co-progenitor';
            labelDesc = 'Turno según régimen acordado';
          }
        }

        if (currentTurn == null) {
          currentTurn = turn;
          currentDesc = labelDesc;
          blockStart = cursor;
        } else if (currentTurn != turn) {
          // Cerrar bloque anterior
          _writeCustodyBlock(buffer, currentTurn, currentDesc ?? 'Régimen familiar', blockStart!, cursor, dtStamp);
          currentTurn = turn;
          currentDesc = labelDesc;
          blockStart = cursor;
        }

        cursor = cursor.add(const Duration(days: 1));
      }

      // Cerrar el último bloque
      if (currentTurn != null && blockStart != null) {
        _writeCustodyBlock(buffer, currentTurn, currentDesc ?? 'Régimen familiar', blockStart, cursor, dtStamp);
      }
    }

    buffer.writeln('END:VCALENDAR');
    return buffer.toString();
  }

  static void _writeCustodyBlock(
    StringBuffer buffer,
    String summary,
    String description,
    DateTime start,
    DateTime end,
    String dtStamp,
  ) {
    buffer.writeln('BEGIN:VEVENT');
    buffer.writeln('UID:custody-${_formatDateOnly(start)}-${_formatDateOnly(end)}@coparenting.mx');
    buffer.writeln('DTSTAMP:$dtStamp');
    buffer.writeln('DTSTART;VALUE=DATE:${_formatDateOnly(start)}');
    buffer.writeln('DTEND;VALUE=DATE:${_formatDateOnly(end)}');
    buffer.writeln('SUMMARY:$summary');
    buffer.writeln('DESCRIPTION:$description');
    buffer.writeln('TRANSP:TRANSPARENT'); // No bloquea disponibilidad para citas
    buffer.writeln('STATUS:CONFIRMED');
    buffer.writeln('END:VEVENT');
  }

  /// Abre el archivo .ics en el dispositivo Android mediante el Intent del sistema.
  static Future<bool> exportToAndroidDevice(
    BuildContext context, {
    required List<dynamic> events,
    Map<String, dynamic>? custody,
    List<Map<String, dynamic>> holidays = const [],
    int monthsAhead = 3,
  }) async {
    try {
      AppHaptics.light();
      final icsContent = generateIcs(
        events: events,
        custody: custody,
        holidays: holidays,
        monthsAhead: monthsAhead,
      );

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/agenda_copaternidad.ics');
      await file.writeAsString(icsContent, flush: true);

      // Guardar registro de exportación
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLastExportTime, DateTime.now().toIso8601String());
      await prefs.setInt(_prefLastExportCount, events.length);

      // Abrir en Android con open_filex
      final openResult = await OpenFilex.open(
        file.path,
        type: 'text/calendar',
      );

      AppHaptics.success();

      // Si por alguna razón la app de calendario nativa no abrió directo, compartir archivo
      if (openResult.type != ResultType.done) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'text/calendar')],
            subject: 'Agenda CoPaternidad MX',
            text: 'Aquí está tu agenda de CoPaternidad MX para importarla en tu calendario de Android.',
          ),
        );
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '¡Agenda preparada! Confirma en tu app de calendario para guardar los turnos.',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
          ),
        );
      }

      return true;
    } catch (e) {
      debugPrint('Error exportando calendario a Android: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo transferir el calendario: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return false;
    }
  }

  // --- Helpers de cálculo y formateo ---

  static bool? _isParentADay(DateTime day, Map<String, dynamic> arr) {
    final type = (arr['arrangementType'] ?? arr['arrangement_type']) as String? ?? '';
    final config = arr['config'] as Map<String, dynamic>? ?? {};
    final myUserId = familyService.currentUserId;
    final parentAUserId = config['parent_a_user_id'] as String?;

    switch (type) {
      case 'alternating_weeks':
        final refStr = config['reference_date'] as String?;
        if (refStr == null) return null;
        try {
          final ref = DateTime.parse(refStr);
          final dayMidnight = DateTime(day.year, day.month, day.day);
          final refMidnight = DateTime(ref.year, ref.month, ref.day);
          final weeksSinceRef = dayMidnight.difference(refMidnight).inDays ~/ 7;
          final parentAHasThisWeek = weeksSinceRef % 2 == 0;
          if (parentAUserId == null) return parentAHasThisWeek;
          return parentAUserId == myUserId ? parentAHasThisWeek : !parentAHasThisWeek;
        } catch (_) {
          return null;
        }

      case '5_2_2_5':
        final refStr = config['reference_date'] as String?;
        if (refStr == null) return null;
        try {
          final ref = DateTime.parse(refStr);
          final dayMidnight = DateTime(day.year, day.month, day.day);
          final refMidnight = DateTime(ref.year, ref.month, ref.day);
          final diff = ((dayMidnight.difference(refMidnight).inDays) % 14 + 14) % 14;
          final isParentA = diff < 5 || (diff >= 7 && diff < 9);
          if (parentAUserId == null) return isParentA;
          return parentAUserId == myUserId ? isParentA : !isParentA;
        } catch (_) {
          return null;
        }

      case 'fixed_days':
        final parentADays = (config['parent_a_days'] as List<dynamic>?)
            ?.map((e) => e as int)
            .toList() ?? [];
        final weekday = day.weekday;
        final isParentA = parentADays.contains(weekday);
        if (parentAUserId == null) return isParentA;
        return parentAUserId == myUserId ? isParentA : !isParentA;

      default:
        return null;
    }
  }

  static Map<String, dynamic>? _getHolidayForDay(DateTime day, List<Map<String, dynamic>> holidays) {
    final dayStr =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    for (final h in holidays) {
      final start = h['start_date'] as String?;
      final end = h['end_date'] as String?;
      if (start != null && end != null) {
        if (dayStr.compareTo(start) >= 0 && dayStr.compareTo(end) <= 0) {
          return h;
        }
      }
    }
    return null;
  }

  static String _formatUtcDateTime(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}${_twoDigits(u.month)}${_twoDigits(u.day)}T${_twoDigits(u.hour)}${_twoDigits(u.minute)}${_twoDigits(u.second)}Z';
  }

  static String _formatLocalDateTime(DateTime dt) {
    return '${dt.year}${_twoDigits(dt.month)}${_twoDigits(dt.day)}T${_twoDigits(dt.hour)}${_twoDigits(dt.minute)}00';
  }

  static String _formatDateOnly(DateTime dt) {
    return '${dt.year}${_twoDigits(dt.month)}${_twoDigits(dt.day)}';
  }

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  static String _escapeText(String text) {
    return text
        .replaceAll('\\', '\\\\')
        .replaceAll(';', '\\;')
        .replaceAll(',', '\\,')
        .replaceAll('\n', '\\n');
  }
}

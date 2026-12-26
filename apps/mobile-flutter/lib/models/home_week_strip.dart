import 'custody_calendar.dart';
import 'home_summary.dart' show dayOnly;

/// Un dia de la franja de 7 dias del Inicio.
class HomeWeekDay {
  final DateTime day;

  /// true = contigo, false = otro progenitor, null = sin turno.
  final bool? isMine;
  final bool isToday;

  /// El turno cambia este dia (hay intercambio).
  final bool isHandover;
  const HomeWeekDay({
    required this.day,
    required this.isMine,
    required this.isToday,
    required this.isHandover,
  });
}

/// Hoy y los 6 dias siguientes con el resolutor real de custodia (incluye
/// intercambios aceptados).
List<HomeWeekDay> buildHomeWeek({
  required CustodyResolver resolver,
  required DateTime now,
}) {
  final today = dayOnly(now);
  bool? mine(DayOwner o) => switch (o) {
    DayOwner.me => true,
    DayOwner.other => false,
    DayOwner.none => null,
  };
  return [
    for (var i = 0; i < 7; i++)
      () {
        final d = today.add(Duration(days: i));
        final owner = resolver.ownerOn(d);
        final prev = resolver.ownerOn(d.subtract(const Duration(days: 1)));
        return HomeWeekDay(
          day: d,
          isMine: mine(owner),
          isToday: i == 0,
          isHandover:
              owner != DayOwner.none && prev != DayOwner.none && prev != owner,
        );
      }(),
  ];
}

/// Proximo intercambio de la semana; [time] solo si existe un evento de tipo
/// entrega ese dia con hora registrada (el regimen no guarda hora).
class NextHandoff {
  final DateTime day;
  final String? time; // HH:mm
  final String? place;
  const NextHandoff(this.day, this.time, {this.place});
}

/// Hora (HH:mm) del intercambio de [day] si hay un evento de tipo entrega
/// con hora registrada; null si no (nunca se inventa).
String? handoffTimeOn(
  List<dynamic> events,
  DateTime day, {
  String? configTime,
}) {
  // La hora del regimen (handover_time) manda; el evento de entrega es respaldo.
  if (configTime != null) return configTime;
  final times = <String>[];
  for (final raw in events.whereType<Map>()) {
    final e = Map<String, dynamic>.from(raw);
    final ed = e['eventDate'] ?? e['date'];
    if (ed == null || ed.toString().length < 10) continue;
    final d = DateTime.tryParse(ed.toString().substring(0, 10));
    if (d == null || dayOnly(d) != dayOnly(day)) continue;
    if (e['cancelledAt'] != null || e['cancelled_at'] != null) continue;
    if (eventKind(e) != ActivityKind.entrega) continue;
    final t = _hhmm(e['time'] ?? e['eventTime']);
    if (t != null) times.add(t);
  }
  times.sort();
  return times.isEmpty ? null : times.first;
}

NextHandoff? findNextHandoff(
  List<HomeWeekDay> week,
  List<dynamic> events,
  DateTime now, {
  Map<String, dynamic>? arrangement,
}) {
  final cfgTime = handoverTimeOf(arrangement);
  final place = handoverPlaceOf(arrangement);
  for (final d in week) {
    if (d.isHandover) {
      return NextHandoff(
        d.day,
        handoffTimeOn(events, d.day, configTime: cfgTime),
        place: place,
      );
    }
  }
  return null;
}

String? _hhmm(dynamic raw) {
  if (raw == null) return null;
  final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw.toString().trim());
  if (m == null) return null;
  final h = int.parse(m.group(1)!);
  final mi = int.parse(m.group(2)!);
  if (h > 23 || mi > 59) return null;
  return '${h.toString().padLeft(2, '0')}:${m.group(2)}';
}

DateTime _at(DateTime day, String hhmm) {
  final p = hhmm.split(':');
  return DateTime(
    day.year,
    day.month,
    day.day,
    int.parse(p[0]),
    int.parse(p[1]),
  );
}

String _placeTail(NextHandoff h) => h.place == null ? '' : ' · ${h.place}';

const _dow = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

/// "Intercambio hoy 18:00 · en 3 h". Sin hora registrada lo dice, no la inventa.
String handoffLabel(NextHandoff h, DateTime now) {
  final today = dayOnly(now);
  final diffDays = h.day.difference(today).inDays;
  final when = diffDays == 0
      ? 'hoy'
      : diffDays == 1
      ? 'mañana'
      : 'el ${_dow[h.day.weekday - 1]} ${h.day.day}';
  if (h.time == null) {
    final tail = diffDays <= 1 ? 'sin hora registrada' : 'en $diffDays días';
    return 'Intercambio $when · $tail${_placeTail(h)}';
  }
  final at = _at(h.day, h.time!);
  final diff = at.difference(now);
  final String tail;
  if (diff.isNegative) {
    tail = 'ya pasó';
  } else if (diff.inMinutes < 60) {
    tail = 'en ${diff.inMinutes < 1 ? 1 : diff.inMinutes} min';
  } else if (diff.inHours < 24) {
    tail = 'en ${diff.inHours} h';
  } else {
    tail = 'en ${diff.inDays} ${diff.inDays == 1 ? 'día' : 'días'}';
  }
  return 'Intercambio $when ${h.time} · $tail${_placeTail(h)}';
}

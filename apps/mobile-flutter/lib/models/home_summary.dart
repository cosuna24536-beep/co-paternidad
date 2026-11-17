import 'custody_calendar.dart';
import 'expense_logic.dart';

/// Logica pura de Inicio. Todo se deriva de datos reales de la API; si un dato
/// no existe (hora o lugar de entrega, por ejemplo) simplemente no se muestra.

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Quien tiene la custodia en [day] segun el regimen (misma regla que el
/// servidor, calcTurno). null = sin turno fijo ese dia.
String? custodyHolderOn(Map<String, dynamic>? arr, DateTime day) {
  if (arr == null || arr['status'] != 'active') return null;
  final type = arr['arrangement_type']?.toString() ?? '';
  final raw = arr['config'];
  if (raw is! Map) return null;
  final cfg = Map<String, dynamic>.from(raw);
  if (type == 'flexible') return null;
  if (type == 'custom') {
    final isA = parentAHasDay(arr, day);
    if (isA == null) return null;
    final bid = cfg['parent_b_user_id']?.toString();
    return isA ? cfg['parent_a_user_id']?.toString() : (bid != null && bid.isNotEmpty ? bid : null);
  }

  final a = cfg['parent_a_user_id']?.toString();
  final b = cfg['parent_b_user_id']?.toString();

  if (type == 'fixed_days') {
    final n = day.weekday; // 1=lun ... 7=dom
    final aDays = (cfg['parent_a_days'] as List?)?.cast<num>() ?? const [];
    final bDays = (cfg['parent_b_days'] as List?)?.cast<num>() ?? const [];
    if (aDays.contains(n)) return a;
    if (bDays.contains(n)) return b;
    return null;
  }

  final ref = DateTime.tryParse('${cfg['reference_date'] ?? ''}');
  if (ref == null || a == null) return null;
  final diff = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(ref.year, ref.month, ref.day)).inDays;
  final pid = (b != null && b.isNotEmpty) ? b : null;

  if (type == 'alternating_weeks') {
    final week = (diff / 7).floor();
    return ((week % 2) + 2) % 2 == 0 ? a : pid;
  }
  if (type == '5_2_2_5') {
    final d = ((diff % 14) + 14) % 14;
    final isA = d <= 4 || (d >= 7 && d <= 8);
    return isA ? a : pid;
  }
  return null;
}

/// Tramo actual de custodia: desde cuando y hasta cuando.
class CustodyRun {
  final String holderId;

  /// Primer dia del tramo; null si no se encuentra inicio (mismo padre siempre).
  final DateTime? since;

  /// Primer dia del otro padre/madre (el dia de la entrega); null si no hay.
  final DateTime? handoffDay;
  final String? nextHolderId;
  const CustodyRun({
    required this.holderId,
    this.since,
    this.handoffDay,
    this.nextHolderId,
  });
}

CustodyRun? currentCustodyRun(Map<String, dynamic>? arr, DateTime now) {
  final today = dayOnly(now);
  final holder = custodyHolderOn(arr, today);
  if (holder == null) return null;

  DateTime? since;
  for (var i = 1; i <= 30; i++) {
    final d = today.subtract(Duration(days: i));
    if (custodyHolderOn(arr, d) != holder) {
      since = today.subtract(Duration(days: i - 1));
      break;
    }
  }

  DateTime? handoff;
  String? next;
  for (var i = 1; i <= 30; i++) {
    final d = today.add(Duration(days: i));
    final h = custodyHolderOn(arr, d);
    if (h != holder) {
      handoff = d;
      next = h;
      break;
    }
  }
  return CustodyRun(
    holderId: holder,
    since: since,
    handoffDay: handoff,
    nextHolderId: next,
  );
}

/// Dias del mes (hasta hoy incluido) con custodia de [userId], y dias del mes
/// con turno asignado hasta hoy. null si el regimen no define turnos.
({int mine, int assigned})? custodyDaysThisMonth(
  Map<String, dynamic>? arr,
  String? userId,
  DateTime now,
) {
  if (userId == null) return null;
  var mine = 0;
  var assigned = 0;
  for (var d = 1; d <= now.day; d++) {
    final h = custodyHolderOn(arr, DateTime(now.year, now.month, d));
    if (h == null) continue;
    assigned++;
    if (h == userId) mine++;
  }
  return assigned == 0 ? null : (mine: mine, assigned: assigned);
}

/// Gastos abiertos (no pagados, que cuentan en balance).
List<Map<dynamic, dynamic>> openExpenses(List<dynamic> expenses) => expenses
    .whereType<Map>()
    .where((e) => !isExpenseSettled(e) && expenseCounts(e))
    .toList();

/// Gastos con comprobante o aprobacion por resolver (abiertos, no mios).
int expensesAwaitingMe(List<dynamic> expenses, String? myUserId) => expenses
    .whereType<Map>()
    .where(
      (e) =>
          expenseState(e) == ExpenseState.open &&
          (e['paidByUserId'] ?? e['paid_by_user_id']) != myUserId &&
          (e['paidByUserId'] ?? e['paid_by_user_id']) != null,
    )
    .length;

/// Fecha (solo dia) de un evento de la API, o null.
DateTime? eventDay(Map<dynamic, dynamic> e) {
  final s = (e['eventDate'] ?? e['date'] ?? '').toString();
  if (s.length < 10) return null;
  final d = DateTime.tryParse(s.length > 10 ? s : '${s}T00:00:00');
  return d == null ? null : dayOnly(d.toLocal());
}

/// Un hito de la tira (proximos 7 dias).
class Milestone {
  final DateTime day;
  final String title;
  final String kind; // 'evento' | 'entrega' | 'gasto'
  const Milestone(this.day, this.title, this.kind);
}

/// Proximos hitos reales: eventos, entrega de custodia y fechas limite de
/// gastos abiertos, de hoy a +[days] dias, ordenados por fecha.
List<Milestone> upcomingMilestones({
  required List<dynamic> events,
  required List<dynamic> expenses,
  required CustodyRun? run,
  required String Function(String? userId) nameOf,
  required DateTime now,
  int days = 7,
}) {
  final today = dayOnly(now);
  final limit = today.add(Duration(days: days));
  final out = <Milestone>[];

  for (final e in events.whereType<Map>()) {
    if (isEventCancelled(e)) continue;
    final d = eventDay(e);
    if (d == null || d.isBefore(today) || d.isAfter(limit)) continue;
    out.add(Milestone(d, (e['title'] ?? 'Evento').toString(), 'evento'));
  }
  if (run?.handoffDay != null &&
      !run!.handoffDay!.isAfter(limit) &&
      run.nextHolderId != null) {
    final next = nameOf(run.nextHolderId);
    out.add(
      Milestone(
        run.handoffDay!,
        next == 'Tú' ? 'Te toca la custodia' : 'Entrega a $next',
        'entrega',
      ),
    );
  }
  for (final e in openExpenses(expenses)) {
    final d = expenseDueDate(e);
    if (d == null || d.isBefore(today) || d.isAfter(limit)) continue;
    out.add(
      Milestone(d, 'Vence: ${(e['description'] ?? 'Gasto')}', 'gasto'),
    );
  }
  out.sort((a, b) => a.day.compareTo(b.day));
  return out;
}

const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// "hoy", "mañana" o "lun 17 nov".
String relativeDayLabel(DateTime day, DateTime now) {
  final diff = dayOnly(day).difference(dayOnly(now)).inDays;
  if (diff == 0) return 'hoy';
  if (diff == 1) return 'mañana';
  return '${_dias[day.weekday - 1]} ${day.day} ${_meses[day.month - 1]}';
}

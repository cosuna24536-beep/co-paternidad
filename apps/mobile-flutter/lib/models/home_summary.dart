import '../utils/money.dart';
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

/// Resuelve el primer nombre real de un progenitor ('Tú' o su nombre).
String resolveParentName({
  required String? userId,
  required String? myUserId,
  required List<Map<String, dynamic>> members,
  String fallback = 'Otro progenitor',
}) {
  if (userId != null && userId.isNotEmpty && userId == myUserId) return 'Tú';
  for (final m in members) {
    final mid = (m['userId'] ?? m['id'])?.toString();
    if (mid == userId) {
      final raw = (m['displayName'] ?? m['display_name'] ?? '').toString().trim();
      if (raw.isNotEmpty) {
        return raw.split(RegExp(r'\s+')).first;
      }
    }
  }
  return fallback;
}

/// Primer miembro activo distinto a [myUserId], o null.
Map<String, dynamic>? otherParentMember({
  required String? myUserId,
  required List<Map<String, dynamic>> members,
}) {
  for (final m in members) {
    if (m['isActive'] == false) continue;
    final mid = (m['userId'] ?? m['user_id'] ?? m['id'])?.toString();
    if (mid == null || mid.isEmpty || mid == myUserId) continue;
    return m;
  }
  return null;
}

/// Primer nombre del otro progenitor vinculado en la familia, o null.
String? otherParentFirstName({
  required String? myUserId,
  required List<Map<String, dynamic>> members,
}) {
  final other = otherParentMember(myUserId: myUserId, members: members);
  if (other == null) return null;
  final raw = (other['displayName'] ?? other['display_name'] ?? '').toString().trim();
  if (raw.isNotEmpty) {
    return raw.split(RegExp(r'\s+')).first;
  }
  return null;
}

/// Alergia médica relevante para mostrar en Inicio con estilo de alerta.
class ChildAllergyAlert {
  final String name;
  final String severity;
  final String? notes;

  const ChildAllergyAlert({
    required this.name,
    required this.severity,
    this.notes,
  });

  bool get isSevere => severity == 'grave';
}

/// Extrae y ordena alergias por severidad (grave > moderada > leve).
List<ChildAllergyAlert> extractChildAllergies(Map<String, dynamic>? medical) {
  final raw = medical?['allergies'];
  if (raw is! List) return const [];
  final out = <ChildAllergyAlert>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final name = (entry['name'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final sevRaw = (entry['severity'] ?? 'leve').toString().trim().toLowerCase();
    final sev = (sevRaw == 'grave' || sevRaw == 'moderada' || sevRaw == 'leve')
        ? sevRaw
        : 'leve';
    final notesRaw = (entry['notes'] ?? '').toString().trim();
    out.add(
      ChildAllergyAlert(
        name: name,
        severity: sev,
        notes: notesRaw.isEmpty ? null : notesRaw,
      ),
    );
  }
  int rank(String s) => switch (s) {
    'grave' => 0,
    'moderada' => 1,
    _ => 2,
  };
  out.sort((a, b) {
    final cmp = rank(a.severity).compareTo(rank(b.severity));
    return cmp != 0 ? cmp : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return out;
}

enum HomeAttentionKind {
  custodyProposal,
  custodySwap,
  expenseToApprove,
  expensePastDue,
  expenseOverdue,
  missingReceipt,
  swapTomorrow,
  unreadMessages,
}

enum HomeAttentionUrgency { high, medium, info }

/// Solicitud o alerta unificada para la sección "Requiere tu atención".
class HomeAttentionItem {
  final String id;
  final HomeAttentionKind kind;
  final HomeAttentionUrgency urgency;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String actionLabel;
  final String? meta;

  /// Cuando ocurre o ocurrio ("Mañana", "Venció el 05/12"). Solo si hay un
  /// dato real detras; nunca se inventa.
  final String? whenLabel;
  final Map<String, dynamic>? swap;
  final FamilyAlert? alert;
  final Map<dynamic, dynamic>? expense;

  const HomeAttentionItem({
    required this.id,
    required this.kind,
    required this.urgency,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.meta,
    this.whenLabel,
    this.swap,
    this.alert,
    this.expense,
  });
}

/// Orden de urgencia real: intercambio proximo, gasto vencido, acuerdo por
/// confirmar, y al final lo demas informativo.
int attentionRank(HomeAttentionKind kind) => switch (kind) {
  HomeAttentionKind.swapTomorrow => 0,
  HomeAttentionKind.expensePastDue => 1,
  HomeAttentionKind.custodyProposal => 2,
  HomeAttentionKind.custodySwap => 3,
  HomeAttentionKind.expenseToApprove => 4,
  HomeAttentionKind.expenseOverdue => 5,
  HomeAttentionKind.missingReceipt => 6,
  HomeAttentionKind.unreadMessages => 7,
};

String _dmy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

String? _dateLabel(dynamic raw, String prefix) {
  if (raw == null) return null;
  final s = raw.toString();
  if (s.length < 10) return null;
  final d = DateTime.tryParse(s.substring(0, 10));
  return d == null ? null : '$prefix ${_dmy(d)}';
}

String _expenseIdOf(Map<dynamic, dynamic>? e) =>
    (e?['id'] ?? e?['expenseId'] ?? '').toString();

/// Construye la lista priorizada por urgencia y deduplicada por gasto.
List<HomeAttentionItem> buildAttentionItems({
  required Map<String, dynamic>? arrangement,
  required List<dynamic> swaps,
  required List<dynamic> expenses,
  required List<FamilyAlert> alerts,
  required ({int count, String? senderName})? unread,
  required String? myUserId,
  required String Function(String?) nameOf,
  required DateTime now,
  String? otherParentName,
}) {
  final out = <HomeAttentionItem>[];
  final seenExpenseIds = <String>{};

  // 0a. Acuerdo de custodia por confirmar (propuesta pendiente).
  if (arrangement != null && arrangement['status']?.toString() == 'pending') {
    final proposedBy = arrangement['proposed_by_user_id']?.toString();
    final mine = proposedBy != null && proposedBy == myUserId;
    out.add(
      HomeAttentionItem(
        id: 'arrangement_pending',
        kind: HomeAttentionKind.custodyProposal,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Acuerdo por confirmar',
        title: mine
            ? 'Esperando confirmación del acuerdo de custodia'
            : 'Hay una propuesta de custodia por confirmar',
        subtitle: mine
            ? 'Tu propuesta sigue pendiente de respuesta.'
            : 'Revísala y confirma o ajusta el acuerdo.',
        actionLabel: mine ? 'Ver propuesta' : 'Revisar acuerdo',
        whenLabel: _dateLabel(
          arrangement['created_at'] ?? arrangement['proposed_at'],
          'Propuesto el',
        ),
      ),
    );
  }

  // 0b. Gastos vencidos por fecha limite (pendientes, no privados).
  for (final raw in expenses) {
    if (raw is! Map) continue;
    if (!expenseCounts(raw) || expenseIsPrivate(raw)) continue;
    if (!isExpenseOverdue(raw, now)) continue;
    final id = _expenseIdOf(raw);
    if (id.isNotEmpty && !seenExpenseIds.add(id)) continue;
    final due = expenseDueDate(raw);
    final desc = (raw['description'] ?? 'Gasto compartido').toString();
    out.add(
      HomeAttentionItem(
        id: 'expense_pastdue_${id.isEmpty ? out.length : id}',
        kind: HomeAttentionKind.expensePastDue,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Gasto vencido',
        title: desc,
        subtitle: 'Pasó su fecha límite y sigue pendiente.',
        actionLabel: 'Ver gasto',
        meta: fmtMxn(expenseAmount(raw)),
        whenLabel: due == null ? null : 'Venció el ${_dmy(due)}',
        expense: raw,
      ),
    );
  }

  // 1. Solicitudes de cambio de turno activas (CustodySwapCard).
  for (final raw in swaps) {
    if (raw is! Map) continue;
    final swap = Map<String, dynamic>.from(raw);
    final status = swap['status']?.toString();
    if (status != 'pending' && status != 'counter_proposed') continue;
    final requesterId = swap['requester_id']?.toString();
    final isMine = requesterId != null && requesterId == myUserId;
    final other = isMine
        ? (otherParentName != null && otherParentName.isNotEmpty
              ? otherParentName
              : 'Otro progenitor')
        : nameOf(requesterId);
    final swapId = (swap['id'] ?? out.length).toString();
    out.add(
      HomeAttentionItem(
        id: 'swap_$swapId',
        kind: HomeAttentionKind.custodySwap,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Cambio de turno',
        title: isMine
            ? 'Esperando respuesta de $other'
            : '$other propone cambio de turno',
        subtitle: 'Revisa las fechas y responde a la solicitud.',
        actionLabel: 'Responder',
        whenLabel: _dateLabel(
          swap['proposed_date'] ?? swap['original_date'],
          'Cambio para el',
        ),
        swap: swap,
      ),
    );
  }

  // 2. Gastos abiertos registrados por el otro progenitor pendientes de revisión.
  for (final raw in expenses) {
    if (raw is! Map) continue;
    if (!expenseCounts(raw) || isExpenseSettled(raw)) continue;
    if (expenseState(raw) != ExpenseState.open) continue;
    final paidBy = (raw['paidByUserId'] ?? raw['paid_by_user_id'])?.toString();
    if (paidBy == null || paidBy == myUserId) continue;

    final id = _expenseIdOf(raw);
    if (id.isNotEmpty && !seenExpenseIds.add(id)) continue;
    final desc = (raw['description'] ?? 'Gasto compartido').toString();
    final amount = expenseAmount(raw);
    final amountStr = fmtMxn(amount);
    final share = expenseOtherShare(raw);
    final shareStr = fmtMxn(share);

    out.add(
      HomeAttentionItem(
        id: 'expense_review_${id.isEmpty ? out.length : id}',
        kind: HomeAttentionKind.expenseToApprove,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Gasto por revisar',
        title: desc,
        subtitle: '${nameOf(paidBy)} registró este gasto · Tu parte: $shareStr',
        actionLabel: 'Revisar gasto',
        whenLabel: _dateLabel(raw['createdAt'] ?? raw['created_at'], 'Registrado el'),
        meta: amountStr,
        expense: raw,
      ),
    );
  }

  // 3. Intercambio acordado para mañana.
  for (final a in alerts) {
    if (a.kind != AlertKind.swapTomorrow) continue;
    out.add(
      HomeAttentionItem(
        id: 'swap_tomorrow_${out.length}',
        kind: HomeAttentionKind.swapTomorrow,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Intercambio mañana',
        title: a.title,
        subtitle: a.message,
        actionLabel: 'Ver calendario',
        whenLabel: 'Mañana',
        alert: a,
      ),
    );
  }

  // 4. Gastos pendientes > 7 días (deduplicando si ya está en revisión).
  for (final a in alerts) {
    if (a.kind != AlertKind.pendingOver7Days) continue;
    final expId = _expenseIdOf(a.expense);
    if (expId.isNotEmpty && seenExpenseIds.contains(expId)) continue;
    if (expId.isNotEmpty) seenExpenseIds.add(expId);
    final hasSettle = a.actions.contains(AlertAction.settle);
    final amount = a.expense == null ? null : expenseAmount(a.expense!);
    out.add(
      HomeAttentionItem(
        id: 'overdue_${expId.isEmpty ? out.length : expId}',
        kind: HomeAttentionKind.expenseOverdue,
        urgency: HomeAttentionUrgency.medium,
        badgeLabel: 'Pendiente > 7 días',
        title: a.title,
        subtitle: a.message,
        actionLabel: hasSettle ? 'Liquidar mi parte' : 'Ver detalle',
        meta: amount == null
            ? null
            : fmtMxn(amount),
        alert: a,
        expense: a.expense,
      ),
    );
  }

  // 5. Gastos sin comprobante (deduplicando contra ítems ya mostrados del mismo gasto).
  for (final a in alerts) {
    if (a.kind != AlertKind.missingReceipt) continue;
    final expId = _expenseIdOf(a.expense);
    if (expId.isNotEmpty && seenExpenseIds.contains(expId)) continue;
    if (expId.isNotEmpty) seenExpenseIds.add(expId);
    final attach = a.actions.contains(AlertAction.attachReceipt);
    final amount = a.expense == null ? null : expenseAmount(a.expense!);
    out.add(
      HomeAttentionItem(
        id: 'receipt_${expId.isEmpty ? out.length : expId}',
        kind: HomeAttentionKind.missingReceipt,
        urgency: HomeAttentionUrgency.medium,
        badgeLabel: 'Comprobante',
        title: a.title,
        subtitle: a.message,
        actionLabel: attach ? 'Adjuntar comprobante' : 'Solicitar comprobante',
        meta: amount == null
            ? null
            : fmtMxn(amount),
        alert: a,
        expense: a.expense,
      ),
    );
  }

  // 6. Mensajes sin leer (un solo ítem unificado).
  if (unread != null && unread.count > 0) {
    final sender = (unread.senderName ?? '').trim();
    final firstSender = sender.isEmpty
        ? 'Otro progenitor'
        : sender.split(RegExp(r'\s+')).first;
    out.add(
      HomeAttentionItem(
        id: 'unread_messages',
        kind: HomeAttentionKind.unreadMessages,
        urgency: HomeAttentionUrgency.info,
        badgeLabel: 'Mensajes',
        title:
            '${unread.count} ${unread.count == 1 ? 'mensaje sin leer' : 'mensajes sin leer'}',
        subtitle: 'Conversación con $firstSender',
        actionLabel: 'Abrir chat',
      ),
    );
  }

  // Orden estable por urgencia real (ver [attentionRank]).
  final indexed = [for (var i = 0; i < out.length; i++) (i, out[i])];
  indexed.sort((a, b) {
    final c = attentionRank(a.$2.kind).compareTo(attentionRank(b.$2.kind));
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

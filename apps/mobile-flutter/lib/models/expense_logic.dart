import '../demo/demo_mode.dart';
import '../utils/money.dart';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Categorías fijas de gasto (clave = valor que guarda la API).
class ExpenseCategory {
  final String key;
  final String label;
  const ExpenseCategory(this.key, this.label);
}

const List<ExpenseCategory> kExpenseCategories = [
  ExpenseCategory('colegiatura', 'Colegiatura'),
  ExpenseCategory('salud', 'Salud'),
  ExpenseCategory('alimentacion', 'Alimentación'),
  ExpenseCategory('ropa', 'Ropa'),
  ExpenseCategory('transporte', 'Transporte'),
  ExpenseCategory('actividades', 'Actividades'),
  ExpenseCategory('otros', 'Otros'),
];

/// Clave de categoría de un gasto; los gastos viejos (sin categoría) son 'otros'.
String expenseCategoryKey(Map<dynamic, dynamic> e) {
  final raw = e['category']?.toString();
  return kExpenseCategories.any((c) => c.key == raw) ? raw! : 'otros';
}

String expenseCategoryLabel(String key) => kExpenseCategories
    .firstWhere((c) => c.key == key, orElse: () => kExpenseCategories.last)
    .label;

double expenseAmount(Map<dynamic, dynamic> e) =>
    double.tryParse((e['amountMXN'] ?? e['amount_mxn'] ?? '0').toString()) ??
    0.0;

bool isExpenseSettled(Map<dynamic, dynamic> e) =>
    ((e['status'] as String?) ?? 'pending').toLowerCase() == 'settled';

DateTime? _dateOnly(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString();
  if (s.length < 10) return null;
  final d = DateTime.tryParse(s.substring(0, 10));
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

DateTime? expenseDueDate(Map<dynamic, dynamic> e) =>
    _dateOnly(e['dueDate'] ?? e['due_date']);

/// Vencido = pendiente con fecha límite anterior a hoy.
bool isExpenseOverdue(Map<dynamic, dynamic> e, DateTime now) {
  if (isExpenseSettled(e)) return false;
  final due = expenseDueDate(e);
  if (due == null) return false;
  return due.isBefore(DateTime(now.year, now.month, now.day));
}

bool expenseHasReceipt(Map<dynamic, dynamic> e) =>
    (e['evidenceFileId'] ?? e['evidence_file_id']) != null;

// ── Estados y reparto ─────────────────────────────────────────────────────

/// Estado visible del gasto. La API guarda `status` (pending/settled) y
/// `approvalStatus` (open/approved/rejected/suggested); aqui se combinan.
enum ExpenseState { open, approved, rejected, paid, suggested }

String _approval(Map<dynamic, dynamic> e) =>
    (e['approvalStatus'] ?? e['approval_status'] ?? 'open')
        .toString()
        .toLowerCase();

ExpenseState expenseState(Map<dynamic, dynamic> e) {
  if (isExpenseSettled(e)) return ExpenseState.paid;
  switch (_approval(e)) {
    case 'rejected':
      return ExpenseState.rejected;
    case 'approved':
      return ExpenseState.approved;
    case 'suggested':
      return ExpenseState.suggested;
    default:
      return ExpenseState.open;
  }
}

String expenseStateLabel(ExpenseState s) => switch (s) {
  ExpenseState.open => 'Abierto',
  ExpenseState.approved => 'Aprobado',
  ExpenseState.rejected => 'Rechazado',
  ExpenseState.paid => 'Pagado',
  ExpenseState.suggested => 'Sugerido',
};

/// Privados, rechazados y sugerencias no entran al balance ni a las graficas.
bool expenseCounts(Map<dynamic, dynamic> e) {
  if (expenseIsPrivate(e)) return false;
  final s = expenseState(e);
  return s != ExpenseState.rejected && s != ExpenseState.suggested;
}

bool expenseIsPrivate(Map<dynamic, dynamic> e) =>
    (e['isPrivate'] ?? e['is_private']) == true;

String? expenseNotes(Map<dynamic, dynamic> e) {
  final n = (e['notes'] ?? '').toString().trim();
  return n.isEmpty ? null : n;
}

DateTime? expensePurchaseDate(Map<dynamic, dynamic> e) =>
    _dateOnly(e['purchaseDate'] ?? e['purchase_date']);

int expenseSplitPctA(Map<dynamic, dynamic> e) {
  final v = e['splitPctA'] ?? e['split_pct_a'];
  final n = v is num ? v.toInt() : int.tryParse('$v');
  return (n ?? 50).clamp(1, 99);
}

/// Reparte [amount] en centavos: (quien registra, el otro). Siempre suman
/// exactamente [amount]; el centavo sobrante se queda con quien registra.
({double payer, double other}) splitAmount(double amount, int pctPayer) {
  final cents = (amount * 100).round();
  final other = (cents * (100 - pctPayer) / 100).floor();
  return (payer: (cents - other) / 100, other: other / 100);
}

/// Lo que debe el otro padre/madre de este gasto (parte que no pago).
/// Un gasto privado no genera deuda.
double expenseOtherShare(Map<dynamic, dynamic> e) => expenseIsPrivate(e)
    ? 0
    : splitAmount(expenseAmount(e), expenseSplitPctA(e)).other;

/// Linea de desglose de cada gasto en la lista.
String expenseBreakdownLine(Map<dynamic, dynamic> e,
    {required bool isMine, required bool isSettled}) {
  if (expenseIsPrivate(e)) return 'Privado · no entra al balance';
  final share =
      '${fmtMoney(expenseOtherShare(e), 2)} (${100 - expenseSplitPctA(e)}%)';
  if (isSettled) return 'Liquidado · parte del otro $share';
  return isMine ? 'Te deben $share' : 'Debes $share';
}

// ── Borrador local ────────────────────────────────────────────────────────

/// Formulario de gasto en curso. Vive solo en el teléfono hasta que se guarda.
class ExpenseDraft {
  final String description;
  final String amountText;
  final String? childId;
  final int splitPctA;
  final String category;
  final String? dueDate; // yyyy-MM-dd
  final DateTime updatedAt;
  final String? purchaseDate; // yyyy-MM-dd
  final String notes;
  final bool isPrivate;

  const ExpenseDraft({
    required this.description,
    required this.amountText,
    required this.childId,
    required this.splitPctA,
    required this.category,
    required this.dueDate,
    required this.updatedAt,
    this.purchaseDate,
    this.notes = '',
    this.isPrivate = false,
  });

  /// Un borrador vacío no se guarda.
  bool get isEmpty =>
      description.trim().isEmpty &&
      amountText.trim().isEmpty &&
      dueDate == null;

  Map<String, dynamic> toJson() => {
        'description': description,
        'amountText': amountText,
        'childId': childId,
        'splitPctA': splitPctA,
        'category': category,
        'dueDate': dueDate,
        'updatedAt': updatedAt.toIso8601String(),
        'purchaseDate': purchaseDate,
        'notes': notes,
        'isPrivate': isPrivate,
      };

  factory ExpenseDraft.fromJson(Map<String, dynamic> j) => ExpenseDraft(
        description: (j['description'] ?? '').toString(),
        amountText: (j['amountText'] ?? '').toString(),
        childId: j['childId']?.toString(),
        splitPctA: (j['splitPctA'] as num?)?.toInt() ?? 50,
        category: (j['category'] ?? 'otros').toString(),
        dueDate: j['dueDate']?.toString(),
        updatedAt:
            DateTime.tryParse((j['updatedAt'] ?? '').toString()) ??
            DateTime.now(),
        purchaseDate: j['purchaseDate']?.toString(),
        notes: (j['notes'] ?? '').toString(),
        isPrivate: j['isPrivate'] == true,
      );
}

/// Persistencia local del borrador (uno por familia). No toca la API.
class ExpenseDraftStore {
  static String _key(String familyId) => 'expense_draft_$familyId';

  static Future<ExpenseDraft?> load(String familyId) async {
    if (DemoMode.instance.active) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(familyId));
    if (raw == null) return null;
    try {
      return ExpenseDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String familyId, ExpenseDraft draft) async {
    if (DemoMode.instance.active) return;
    final prefs = await SharedPreferences.getInstance();
    if (draft.isEmpty) {
      await prefs.remove(_key(familyId));
    } else {
      await prefs.setString(_key(familyId), jsonEncode(draft.toJson()));
    }
  }

  static Future<void> clear(String familyId) async {
    if (DemoMode.instance.active) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(familyId));
  }
}

// ── Envío con retraso y Deshacer ─────────────────────────────────────────

/// Ejecuta [action] tras [delay]; [cancel] antes de que dispare lo anula.
class DelayedSend {
  final Duration delay;
  final Future<void> Function() action;
  Timer? _timer;
  bool _cancelled = false;
  bool _fired = false;

  DelayedSend({required this.action, this.delay = const Duration(seconds: 5)}) {
    _timer = Timer(delay, () {
      if (_cancelled) return;
      _fired = true;
      action();
    });
  }

  bool get cancelled => _cancelled;
  bool get fired => _fired;

  /// true si se canceló a tiempo; false si ya se había enviado.
  bool cancel() {
    if (_fired) return false;
    _cancelled = true;
    _timer?.cancel();
    return true;
  }
}

// ── Alertas derivadas (sin backend nuevo) ────────────────────────────────

enum AlertKind { pendingOver7Days, swapTomorrow, missingReceipt }

enum AlertAction { settle, attachReceipt, requestReceipt, openCalendar }

class AlertRow {
  final String label;
  final String value;
  const AlertRow(this.label, this.value);
}

class FamilyAlert {
  final AlertKind kind;
  final String title;
  final String message;
  final List<AlertRow> comparison;
  final List<AlertAction> actions;
  final Map<dynamic, dynamic>? expense;
  const FamilyAlert({
    required this.kind,
    required this.title,
    required this.message,
    required this.comparison,
    required this.actions,
    this.expense,
  });
}

String _money(double v) => fmtMoney(v, 2);

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Lee los datos que ya existen (gastos e intercambios) y arma las alertas.
List<FamilyAlert> deriveAlerts({
  required List<dynamic> expenses,
  required List<dynamic> swaps,
  required String? myUserId,
  required DateTime now,
}) {
  final alerts = <FamilyAlert>[];
  final all = expenses.whereType<Map>().where((e) => !expenseIsPrivate(e)).toList();

  double avg(Iterable<Map> items) {
    final list = items.toList();
    if (list.isEmpty) return 0;
    return list.fold<double>(0, (s, e) => s + expenseAmount(e)) / list.length;
  }

  for (final e in all.where((e) => !isExpenseSettled(e))) {
    final created = DateTime.tryParse((e['createdAt'] ?? '').toString());
    final mine = (e['paidByUserId'] ?? e['paid_by_user_id']) == myUserId;
    final amount = expenseAmount(e);
    final cat = expenseCategoryKey(e);
    final desc = (e['description'] ?? 'Gasto').toString();

    if (created != null &&
        now.difference(created.toLocal()) > const Duration(days: 7)) {
      final days = now.difference(created.toLocal()).inDays;
      final peers = all.where((x) => expenseCategoryKey(x) == cat);
      alerts.add(FamilyAlert(
        kind: AlertKind.pendingOver7Days,
        title: 'Pendiente hace $days días',
        message: '$desc sigue sin liquidarse.',
        comparison: [
          AlertRow('Este gasto', _money(amount)),
          AlertRow('Promedio de ${expenseCategoryLabel(cat)}', _money(avg(peers))),
          AlertRow(
            'Tu parte',
            _money(mine ? amount - expenseOtherShare(e) : expenseOtherShare(e)),
          ),
        ],
        actions: mine ? const [] : const [AlertAction.settle],
        expense: e,
      ));
    }

    if (!expenseHasReceipt(e)) {
      final withReceipt = all.where(expenseHasReceipt);
      alerts.add(FamilyAlert(
        kind: AlertKind.missingReceipt,
        title: 'Gasto sin comprobante',
        message: '$desc no tiene comprobante adjunto.',
        comparison: [
          AlertRow('Este gasto', _money(amount)),
          AlertRow('Promedio con comprobante', _money(avg(withReceipt))),
          AlertRow('Con comprobante', '${withReceipt.length} de ${all.length}'),
        ],
        actions: mine
            ? const [AlertAction.attachReceipt]
            : const [AlertAction.requestReceipt],
        expense: e,
      ));
    }
  }

  final tomorrow = _ymd(DateTime(now.year, now.month, now.day + 1));
  for (final s in swaps.whereType<Map>()) {
    if (s['status'] != 'accepted') continue;
    final dates = [s['original_date'], s['proposed_date'], s['counter_date']]
        .where((d) => d != null)
        .map((d) => d.toString().substring(0, 10))
        .toList();
    if (!dates.contains(tomorrow)) continue;
    alerts.add(FamilyAlert(
      kind: AlertKind.swapTomorrow,
      title: 'Intercambio mañana',
      message: 'Hay un intercambio de custodia acordado para mañana.',
      comparison: [
        AlertRow('Día original', s['original_date']?.toString() ?? '-'),
        AlertRow(
          'Día acordado',
          (s['counter_date'] ?? s['proposed_date'] ?? '-').toString(),
        ),
      ],
      actions: const [AlertAction.openCalendar],
    ));
  }
  return alerts;
}

// ── Balance ───────────────────────────────────────────────────────────────

/// Balance entre los dos padres sobre gastos pendientes y compartidos.
/// Mismas llaves que `/core/expenses/balance` de la API.
Map<String, dynamic> computeExpenseBalance(
  Iterable<dynamic> expenses,
  String? myUserId,
) {
  var iPaid = 0.0;
  var otherPaid = 0.0;
  var owedToMe = 0.0; // lo que el otro me debe por gastos que pague
  var owedByMe = 0.0; // lo que yo debo por gastos que pago el otro
  var pending = 0;
  var settled = 0;
  var totalSettled = 0.0;
  for (final raw in expenses) {
    final e = raw as Map;
    if (!expenseCounts(e)) continue;
    if (isExpenseSettled(e)) {
      settled++;
      totalSettled += expenseAmount(e);
      continue;
    }
    pending++;
    final paidBy = (e['paidByUserId'] ?? e['paid_by_user_id'])?.toString();
    if (paidBy == myUserId) {
      iPaid += expenseAmount(e);
      owedToMe += expenseOtherShare(e);
    } else {
      otherPaid += expenseAmount(e);
      owedByMe += expenseOtherShare(e);
    }
  }
  final total = iPaid + otherPaid;
  final net = ((owedToMe - owedByMe) * 100).round() / 100;
  return {
    'iPaid': iPaid,
    'otherPaid': otherPaid,
    'total': total,
    'iOwe': net < 0 ? -net : 0.0,
    'theyOwe': net > 0 ? net : 0.0,
    'totalCount': pending + settled,
    'pendingCount': pending,
    'settledCount': settled,
    'totalSettled': totalSettled,
  };
}

/// Texto de la tarjeta Balance de Inicio: saldo neto real.
String balanceInsightLabel(double theyOwe, double iOwe) {
  String money(double v) => fmtMoney(v, v % 1 == 0 ? 0 : 2);
  final net = theyOwe - iOwe;
  if (net.abs() < 0.005) return 'Al corriente';
  return net > 0 ? 'Te deben ${money(net)}' : 'Debes ${money(-net)}';
}

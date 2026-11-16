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

  const ExpenseDraft({
    required this.description,
    required this.amountText,
    required this.childId,
    required this.splitPctA,
    required this.category,
    required this.dueDate,
    required this.updatedAt,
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
      );
}

/// Persistencia local del borrador (uno por familia). No toca la API.
class ExpenseDraftStore {
  static String _key(String familyId) => 'expense_draft_$familyId';

  static Future<ExpenseDraft?> load(String familyId) async {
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
    final prefs = await SharedPreferences.getInstance();
    if (draft.isEmpty) {
      await prefs.remove(_key(familyId));
    } else {
      await prefs.setString(_key(familyId), jsonEncode(draft.toJson()));
    }
  }

  static Future<void> clear(String familyId) async {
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

String _money(double v) => '\$${v.toStringAsFixed(2)}';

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
  final all = expenses.whereType<Map>().toList();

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
          AlertRow('Tu parte', _money(amount / 2)),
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

import 'package:shared_preferences/shared_preferences.dart';
import '../utils/money.dart';
import 'expense_logic.dart';

/// Borrador de recordatorio de pago en tono BIFF (breve, informativo, amable,
/// firme). El usuario lo edita y confirma antes de enviarlo por el chat.
String buildExpenseReminderDraft(
  Map<dynamic, dynamic> expense, {
  String? otherName,
}) {
  final title = (expense['description'] ?? expense['title'] ?? 'gasto')
      .toString()
      .trim();
  final share = fmtMoney(expenseOtherShare(expense), 2);
  final due = expenseDueDate(expense);
  final dueText = due == null
      ? ''
      : ' Fecha límite: ${due.day.toString().padLeft(2, '0')}/'
            '${due.month.toString().padLeft(2, '0')}/${due.year}.';
  final hi = (otherName == null || otherName.isEmpty)
      ? 'Hola'
      : 'Hola $otherName';
  return '$hi, te recuerdo el gasto "$title". Tu parte es $share MXN.'
      '$dueText Gracias por confirmar cuando lo hayas realizado.';
}

/// Se puede recordar solo un gasto propio, abierto y que genera deuda.
bool canSendExpenseReminder(
  Map<dynamic, dynamic> expense, {
  required bool isMine,
}) {
  if (!isMine || expenseIsPrivate(expense)) return false;
  final s = expenseState(expense);
  return (s == ExpenseState.open || s == ExpenseState.approved) &&
      expenseOtherShare(expense) > 0;
}

/// Ultimo recordatorio enviado, guardado solo en este dispositivo.
class ExpenseReminderStore {
  static String _key(String expenseId) => 'expense_reminder_last_$expenseId';

  static Future<DateTime?> lastSent(String expenseId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(expenseId));
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }

  static Future<void> markSent(String expenseId, [DateTime? at]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(expenseId),
      (at ?? DateTime.now()).toUtc().toIso8601String(),
    );
  }
}

String reminderDateLabel(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

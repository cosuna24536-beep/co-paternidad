import 'expense_logic.dart';

/// Resumen de estados de gastos, solo clasificacion sobre datos existentes
/// (no toca montos ni el balance del servidor).
class ExpenseStateSummary {
  /// Gastos del otro progenitor abiertos que me tocan pagar.
  final int toPayCount;
  final double toPayAmount;

  /// Gastos mios abiertos que el otro debe: pendientes de recibir.
  final int pendingToReceiveCount;

  /// Gastos mios ya liquidados: recibido.
  final int receivedCount;
  final double receivedAmount;

  /// Abiertos con fecha limite pasada (cualquier direccion).
  final int overdueCount;

  const ExpenseStateSummary({
    required this.toPayCount,
    required this.toPayAmount,
    required this.pendingToReceiveCount,
    required this.receivedCount,
    required this.receivedAmount,
    required this.overdueCount,
  });

  bool get isEmpty =>
      toPayCount == 0 &&
      pendingToReceiveCount == 0 &&
      receivedCount == 0 &&
      overdueCount == 0;
}

ExpenseStateSummary summarizeExpenseStates(
  Iterable<dynamic> expenses, {
  required String? myUserId,
  required DateTime now,
}) {
  var toPayCount = 0, pendingRecv = 0, receivedCount = 0, overdue = 0;
  var toPayAmount = 0.0, receivedAmount = 0.0;
  for (final raw in expenses) {
    if (raw is! Map || !expenseCounts(raw)) continue;
    final mine =
        (raw['paidByUserId'] ?? raw['paid_by_user_id'])?.toString() == myUserId;
    final settled = isExpenseSettled(raw);
    if (settled) {
      if (mine) {
        receivedCount++;
        receivedAmount += expenseOtherShare(raw);
      }
      continue;
    }
    if (isExpenseOverdue(raw, now)) overdue++;
    if (mine) {
      pendingRecv++;
    } else {
      toPayCount++;
      // Lo registro el otro: mi parte es la que no pago quien registro.
      toPayAmount += expenseOtherShare(raw);
    }
  }
  return ExpenseStateSummary(
    toPayCount: toPayCount,
    toPayAmount: toPayAmount,
    pendingToReceiveCount: pendingRecv,
    receivedCount: receivedCount,
    receivedAmount: receivedAmount,
    overdueCount: overdue,
  );
}

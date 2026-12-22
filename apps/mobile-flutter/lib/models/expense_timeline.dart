import 'expense_logic.dart';

/// Reparto real de un gasto (nunca asume 50/50: usa splitPctA del gasto).
class ExpenseSplit {
  final String payerName;
  final String otherName;
  final double payerAmount;
  final double otherAmount;
  final int payerPct;
  const ExpenseSplit({
    required this.payerName,
    required this.otherName,
    required this.payerAmount,
    required this.otherAmount,
    required this.payerPct,
  });
  int get otherPct => 100 - payerPct;
}

/// null para gastos privados (no se reparten).
ExpenseSplit? expenseSplitFor(
  Map<dynamic, dynamic> e, {
  required String payerName,
  required String otherName,
}) {
  if (expenseIsPrivate(e)) return null;
  final pct = expenseSplitPctA(e);
  final parts = splitAmount(expenseAmount(e), pct);
  return ExpenseSplit(
    payerName: payerName,
    otherName: otherName,
    payerAmount: parts.payer,
    otherAmount: parts.other,
    payerPct: pct,
  );
}

enum ExpenseStepKind { registered, reviewed, settled, pendingPayment }

/// Un hito real del gasto. [date] y [actor] son null cuando el dato no existe.
class ExpenseTimelineStep {
  final ExpenseStepKind kind;
  final String label;
  final DateTime? date;
  final String? actor;
  final bool done;
  final String? note;
  const ExpenseTimelineStep({
    required this.kind,
    required this.label,
    this.date,
    this.actor,
    this.done = true,
    this.note,
  });
}

DateTime? _ts(dynamic raw) {
  if (raw == null) return null;
  final d = DateTime.tryParse(raw.toString());
  return d?.toLocal();
}

/// Linea de tiempo: registrado -> revisado -> pagado.
///
/// Solo usa datos existentes. NO hay hito "visto": la API no guarda cuando el
/// otro progenitor abre un gasto. La fecha de revision (`reviewedAt`) existe
/// en la BD pero la API aun no la expone: si llega se muestra, si no, el hito
/// aparece sin fecha (no se inventa).
List<ExpenseTimelineStep> expenseTimeline(
  Map<dynamic, dynamic> e, {
  required String? myUserId,
  required String otherName,
}) {
  String? who(dynamic id) {
    final s = id?.toString();
    if (s == null || s.isEmpty) return null;
    return s == myUserId ? 'Tú' : otherName;
  }

  final steps = <ExpenseTimelineStep>[
    ExpenseTimelineStep(
      kind: ExpenseStepKind.registered,
      label: 'Registrado',
      date: _ts(e['createdAt'] ?? e['created_at']),
      actor: who(e['paidByUserId'] ?? e['paid_by_user_id']),
    ),
  ];

  final approval = (e['approvalStatus'] ?? e['approval_status'] ?? 'open')
      .toString()
      .toLowerCase();
  if (approval == 'approved' || approval == 'rejected') {
    steps.add(
      ExpenseTimelineStep(
        kind: ExpenseStepKind.reviewed,
        label: approval == 'approved' ? 'Aprobado' : 'Rechazado',
        date: _ts(e['reviewedAt'] ?? e['reviewed_at']),
        actor: who(e['reviewedByUserId'] ?? e['reviewed_by_user_id']),
        note: approval == 'rejected'
            ? (e['rejectReason'] ?? e['reject_reason'])?.toString()
            : null,
      ),
    );
  }

  if (isExpenseSettled(e)) {
    steps.add(
      ExpenseTimelineStep(
        kind: ExpenseStepKind.settled,
        label: 'Pagado',
        date: _ts(e['settledAt'] ?? e['settled_at']),
        actor: who(e['settledByUserId'] ?? e['settled_by_user_id']),
      ),
    );
  } else if (approval != 'rejected' && approval != 'suggested') {
    steps.add(
      const ExpenseTimelineStep(
        kind: ExpenseStepKind.pendingPayment,
        label: 'Pago pendiente',
        done: false,
      ),
    );
  }
  return steps;
}

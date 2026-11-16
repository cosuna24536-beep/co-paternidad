import 'expense_logic.dart';

/// Rangos de la grafica de gastos.
enum ExpenseRange { d7, m1, m3, y1 }

String expenseRangeLabel(ExpenseRange r) => switch (r) {
  ExpenseRange.d7 => '7D',
  ExpenseRange.m1 => '1M',
  ExpenseRange.m3 => '3M',
  ExpenseRange.y1 => '1A',
};

class ExpenseBucket {
  final String label;
  final double mine;
  final double other;
  const ExpenseBucket(this.label, this.mine, this.other);
  double get total => mine + other;
}

const _months = [
  'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
  'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
];

DateTime? _created(Map<dynamic, dynamic> e) {
  final p = expensePurchaseDate(e);
  if (p != null) return p;
  final raw = DateTime.tryParse((e['createdAt'] ?? '').toString());
  return raw?.toLocal();
}

/// Gastos que cuentan (sin rechazados ni sugerencias) pagados por mi / por el
/// otro padre, agrupados: 7D por dia, 1M por semana, 3M y 1A por mes.
List<ExpenseBucket> expenseSeries({
  required List<dynamic> expenses,
  required String? myUserId,
  required ExpenseRange range,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final starts = <DateTime>[];
  final labels = <String>[];
  late DateTime end;

  switch (range) {
    case ExpenseRange.d7:
      for (var i = 6; i >= 0; i--) {
        final d = today.subtract(Duration(days: i));
        starts.add(d);
        labels.add('${d.day}');
      }
      end = today.add(const Duration(days: 1));
    case ExpenseRange.m1:
      for (var i = 3; i >= 0; i--) {
        final d = today.subtract(Duration(days: i * 7 + 6));
        starts.add(d);
        labels.add('${d.day}/${d.month}');
      }
      end = today.add(const Duration(days: 1));
    case ExpenseRange.m3:
    case ExpenseRange.y1:
      final n = range == ExpenseRange.m3 ? 3 : 12;
      for (var i = n - 1; i >= 0; i--) {
        final d = DateTime(now.year, now.month - i, 1);
        starts.add(d);
        labels.add(_months[d.month - 1]);
      }
      end = DateTime(now.year, now.month + 1, 1);
  }

  final mine = List<double>.filled(starts.length, 0);
  final other = List<double>.filled(starts.length, 0);
  for (final raw in expenses) {
    if (raw is! Map || !expenseCounts(raw)) continue;
    final d = _created(raw);
    if (d == null) continue;
    final day = DateTime(d.year, d.month, d.day);
    if (day.isBefore(starts.first) || !day.isBefore(end)) continue;
    var idx = 0;
    for (var i = 0; i < starts.length; i++) {
      if (!day.isBefore(starts[i])) idx = i;
    }
    final isMine = (raw['paidByUserId'] ?? raw['paid_by_user_id']) == myUserId;
    if (isMine) {
      mine[idx] += expenseAmount(raw);
    } else {
      other[idx] += expenseAmount(raw);
    }
  }
  return [
    for (var i = 0; i < starts.length; i++)
      ExpenseBucket(labels[i], mine[i], other[i]),
  ];
}

/// Total pagado por cada padre (solo gastos que cuentan).
({double mine, double other}) totalsByParent(
  List<dynamic> expenses,
  String? myUserId,
) {
  var mine = 0.0;
  var other = 0.0;
  for (final raw in expenses) {
    if (raw is! Map || !expenseCounts(raw)) continue;
    final isMine = (raw['paidByUserId'] ?? raw['paid_by_user_id']) == myUserId;
    if (isMine) {
      mine += expenseAmount(raw);
    } else {
      other += expenseAmount(raw);
    }
  }
  return (mine: mine, other: other);
}

/// Total por categoria (solo gastos que cuentan), mayor primero.
List<MapEntry<String, double>> totalsByCategory(List<dynamic> expenses) {
  final totals = <String, double>{};
  for (final raw in expenses) {
    if (raw is! Map || !expenseCounts(raw)) continue;
    final k = expenseCategoryKey(raw);
    totals[k] = (totals[k] ?? 0) + expenseAmount(raw);
  }
  final list = totals.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return list;
}

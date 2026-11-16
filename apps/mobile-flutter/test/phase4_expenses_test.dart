import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/models/expense_stats.dart';

void main() {
  final now = DateTime(2026, 11, 16, 12);

  group('reparto 50/50', () {
    test('suma exacta, centavo sobrante con quien registra', () {
      final s = splitAmount(100.01, 50);
      expect(s.payer + s.other, closeTo(100.01, 1e-9));
      expect(s.other, 50.00);
      expect(s.payer, 50.01);
    });
    test('otros porcentajes', () {
      final s = splitAmount(1000, 70);
      expect(s.payer, 700);
      expect(s.other, 300);
    });
    test('otherShare usa splitPctA del gasto, 50 por defecto', () {
      expect(expenseOtherShare({'amountMXN': 200}), 100);
      expect(expenseOtherShare({'amountMXN': 200, 'splitPctA': 60}), 80);
    });
  });

  group('estados', () {
    test('por defecto Abierto', () {
      expect(expenseState({'status': 'pending'}), ExpenseState.open);
    });
    test('aprobado, rechazado, sugerido', () {
      expect(expenseState({'approvalStatus': 'approved'}), ExpenseState.approved);
      expect(expenseState({'approvalStatus': 'rejected'}), ExpenseState.rejected);
      expect(expenseState({'approvalStatus': 'suggested'}), ExpenseState.suggested);
    });
    test('liquidado gana: Pagado', () {
      expect(
        expenseState({'status': 'settled', 'approvalStatus': 'approved'}),
        ExpenseState.paid,
      );
    });
    test('rechazados y sugerencias no cuentan', () {
      expect(expenseCounts({'approvalStatus': 'rejected'}), false);
      expect(expenseCounts({'approvalStatus': 'suggested'}), false);
      expect(expenseCounts({'approvalStatus': 'approved'}), true);
    });
  });

  group('grafica', () {
    final items = [
      {'paidByUserId': 'a', 'amountMXN': 100, 'purchaseDate': '2026-11-15'},
      {'paidByUserId': 'b', 'amountMXN': 50, 'purchaseDate': '2026-11-14'},
      {'paidByUserId': 'b', 'amountMXN': 999, 'purchaseDate': '2026-11-14', 'approvalStatus': 'rejected'},
      {'paidByUserId': 'a', 'amountMXN': 400, 'purchaseDate': '2026-01-10'},
    ];
    test('7D: 7 barras, ignora rechazados y fuera de rango', () {
      final s = expenseSeries(
        expenses: items, myUserId: 'a', range: ExpenseRange.d7, now: now);
      expect(s.length, 7);
      expect(s.fold<double>(0, (t, b) => t + b.mine), 100);
      expect(s.fold<double>(0, (t, b) => t + b.other), 50);
    });
    test('1A incluye el gasto de enero', () {
      final s = expenseSeries(
        expenses: items, myUserId: 'a', range: ExpenseRange.y1, now: now);
      expect(s.fold<double>(0, (t, b) => t + b.mine), 500);
    });
    test('totales por categoria excluyen rechazados', () {
      final t = totalsByCategory(items);
      expect(t.fold<double>(0, (a, e) => a + e.value), 550);
    });
  });

  group('notas y privado', () {
    test('notas vacias son null', () {
      expect(expenseNotes({'notes': '  '}), isNull);
      expect(expenseNotes({'notes': 'Uniforme'}), 'Uniforme');
    });
    test('borrador conserva fecha, notas y privado', () {
      final d = ExpenseDraft(
        description: 'x', amountText: '1', childId: 'c', splitPctA: 50,
        category: 'otros', dueDate: null, updatedAt: now,
        purchaseDate: '2026-11-01', notes: 'n', isPrivate: true);
      final r = ExpenseDraft.fromJson(d.toJson());
      expect(r.purchaseDate, '2026-11-01');
      expect(r.notes, 'n');
      expect(r.isPrivate, true);
    });
  });
}

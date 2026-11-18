import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/expense_logic.dart';

Map<String, dynamic> _e(num amount, int pct, String paidBy,
        {String status = 'pending', String approval = 'approved'}) =>
    {
      'amountMXN': amount,
      'splitPctA': pct,
      'paidByUserId': paidBy,
      'status': status,
      'approvalStatus': approval,
      'isPrivate': false,
    };

void main() {
  test('50/50 solo: 1850 -> debe 925', () {
    final b = computeExpenseBalance([_e(1850, 50, 'me')], 'me');
    expect(b['theyOwe'], 925.0);
    expect(b['iOwe'], 0.0);
  });

  test('925 (50/50) + 300 (70/30) = 1225', () {
    final b = computeExpenseBalance(
        [_e(1850, 50, 'me'), _e(1000, 70, 'me')], 'me');
    expect(b['theyOwe'], 1225.0);
  });

  test('vista del otro padre: debe 1225', () {
    final b = computeExpenseBalance(
        [_e(1850, 50, 'me'), _e(1000, 70, 'me')], 'other');
    expect(b['iOwe'], 1225.0);
    expect(b['theyOwe'], 0.0);
  });

  test('se compensan gastos pagados por cada uno', () {
    final b = computeExpenseBalance(
        [_e(1000, 70, 'me'), _e(400, 50, 'other')], 'me');
    expect(b['theyOwe'], 100.0); // 300 - 200
  });

  test('liquidados, rechazados y privados no cuentan', () {
    final priv = _e(500, 50, 'me')..['isPrivate'] = true;
    final b = computeExpenseBalance([
      _e(1000, 70, 'me', status: 'settled'),
      _e(1000, 70, 'me', approval: 'rejected'),
      priv,
    ], 'me');
    expect(b['theyOwe'], 0.0);
  });
}

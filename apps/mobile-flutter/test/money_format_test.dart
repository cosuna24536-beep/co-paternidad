import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/utils/money.dart';

void main() {
  test('fmtMoney agrega separador de miles', () {
    expect(fmtMoney(1275, 0), '\$1,275');
    expect(fmtMoney(1275), '\$1,275.00');
    expect(fmtMoney(999.5), '\$999.50');
    expect(fmtMoney(1234567.891), '\$1,234,567.89');
    expect(fmtMoney(-2500, 0), '-\$2,500');
    expect(fmtMoney(0), '\$0.00');
  });
}

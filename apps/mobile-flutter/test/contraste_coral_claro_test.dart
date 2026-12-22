import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

double _lin(double c) =>
    c <= 0.03928 ? c / 12.92 : _pow((c + 0.055) / 1.055, 2.4);
double _pow(double b, double e) => _exp(e * _ln(b));
double _ln(double x) {
  // ln via series on (x-1)/(x+1)
  final y = (x - 1) / (x + 1);
  var s = 0.0, t = y;
  for (var i = 1; i < 400; i += 2) {
    s += t / i;
    t *= y * y;
  }
  return 2 * s;
}

double _exp(double x) {
  var s = 1.0, t = 1.0;
  for (var i = 1; i < 60; i++) {
    t *= x / i;
    s += t;
  }
  return s;
}

double _lum(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double ratio(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  final hi = x > y ? x : y, lo = x > y ? y : x;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const coralLight = Color(0xFFFF6B4A);
  const white = Color(0xFFFFFFFF);
  const cream = Color(0xFFFFF8F0);

  test('claro: texto positivo coral cumple AA 4.5 sobre chip real', () {
    final text = AppTheme.positiveTextColor(false);
    for (final base in [white, cream]) {
      final chipBg = Color.alphaBlend(coralLight.withValues(alpha: 0.12), base);
      expect(ratio(text, chipBg), greaterThanOrEqualTo(4.5));
    }
    // antes (referencia del fallo)
    expect(
      ratio(coralLight, Color.alphaBlend(coralLight.withValues(alpha: 0.12), white)),
      lessThan(4.5),
    );
  });

  test('oscuro: sin cambio de valor y AA se mantiene', () {
    final text = AppTheme.positiveTextColor(true);
    expect(text, AppTheme.secondaryDark);
    expect(text.toARGB32(), 0xFFFFA28B);
    final chipBg = Color.alphaBlend(
      text.withValues(alpha: 0.12),
      const Color(0xFF13223D),
    );
    expect(ratio(text, chipBg), greaterThanOrEqualTo(4.5));
  });
}

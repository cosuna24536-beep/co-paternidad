import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/screens/messages_screen.dart';

void main() {
  final now = DateTime(2026, 11, 18, 20, 0);
  test('hora legible en lista de mensajes', () {
    expect(formatMessageListTime('', now: now), '');
    expect(formatMessageListTime(DateTime(2026, 11, 18, 9, 5).toIso8601String(), now: now), '09:05');
    expect(formatMessageListTime(DateTime(2026, 11, 17, 9, 5).toIso8601String(), now: now), 'Ayer');
    expect(formatMessageListTime(DateTime(2026, 11, 3, 9, 5).toIso8601String(), now: now), '03/11');
  });
}

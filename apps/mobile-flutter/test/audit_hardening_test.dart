import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manifest desactiva allowBackup', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('android:allowBackup="false"'));
  });
  test('el token FCM no se imprime en logs', () {
    final s = File('lib/services/notification_service.dart').readAsStringSync();
    expect(s, isNot(contains(r"Token obtenido: $token")));
  });
  test('tiles Balance e Hijos de Inicio tienen accion', () {
    final s = File('lib/screens/dashboard_screen.dart').readAsStringSync();
    final i = s.indexOf('Widget _buildInsightRow');
    final j = s.indexOf('Widget _buildInsightCard');
    final row = s.substring(i, j);
    expect('onTap:'.allMatches(row).length, 2);
    expect(s, contains('VoidCallback? onTap'));
  });
}

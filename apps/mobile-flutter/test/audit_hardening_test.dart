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
  test('sección Mis hijos de Inicio tiene acción al tocar', () {
    final dash = File('lib/screens/dashboard_screen.dart').readAsStringSync();
    final i = dash.indexOf('Widget _buildChildrenSection');
    final j = dash.indexOf('String _childHeroTag');
    final section = dash.substring(i, j);
    expect(section, contains('HomeChildSummaryCard'));
    expect(section, contains('onTap:'));
    final card = File('lib/widgets/home_attention_section.dart').readAsStringSync();
    expect(card, contains('final VoidCallback onTap;'));
  });
}

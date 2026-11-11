import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/services/deep_link_service.dart';

void main() {
  group('DeepLinkService Tests', () {
    test('extractInviteCode extrae código desde URL de Cloudflare /join', () {
      const url = 'https://coparentingmx.caalisolutions.com/join?code=DEMO9922';
      final code = DeepLinkService.extractInviteCode(url);
      expect(code, 'DEMO9922');
    });

    test('extractInviteCode extrae código desde esquema nativo coparentingmx://join', () {
      const url = 'coparentingmx://join?code=FAMILIA1';
      final code = DeepLinkService.extractInviteCode(url);
      expect(code, 'FAMILIA1');
    });

    test('extractInviteCode extrae código desde path coparentingmx://join/XYZ789', () {
      const url = 'coparentingmx://join/XYZ789';
      final code = DeepLinkService.extractInviteCode(url);
      expect(code, 'XYZ789');
    });

    test('extractInviteCode extrae código desde mensaje libre de WhatsApp', () {
      const msg = 'Hola, únete con este enlace: https://coparentingmx.caalisolutions.com/join?code=AB12CD o usa el código AB12CD';
      final code = DeepLinkService.extractInviteCode(msg);
      expect(code, 'AB12CD');
    });

    test('extractInviteCode procesa código alfanumérico limpio', () {
      const rawCode = '  kL99mN  ';
      final code = DeepLinkService.extractInviteCode(rawCode);
      expect(code, 'KL99MN');
    });

    test('buildInviteMessage incluye enlace directo y código manual', () {
      const testCode = 'PRUEBA26';
      final msg = DeepLinkService.buildInviteMessage(testCode);

      // Verificación de doble modalidad
      expect(msg, contains('https://coparentingmx.caalisolutions.com/join?code=PRUEBA26'));
      expect(msg, contains('PRUEBA26'));
      expect(msg, contains('48 horas'));
    });
  });
}


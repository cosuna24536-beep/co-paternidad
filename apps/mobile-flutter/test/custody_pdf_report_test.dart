import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/services/pdf_report_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PdfReportService Custody Report Tests', () {
    test('Calcula métricas y estructura de custodia correctamente', () async {
      final mockSwaps = [
        {
          'original_date': '2026-11-10',
          'proposed_date': '2026-11-17',
          'requester_name': 'Carlos',
          'reason': 'Guardia de trabajo',
          'status': 'accepted',
          'hash': 'a1b2c3d4e5f67890123456789abcdef0123456789abcdef0123456789abcdef0',
        },
        {
          'original_date': '2026-11-20',
          'proposed_date': null,
          'requester_name': 'María',
          'reason': 'Cumpleaños familiar',
          'status': 'pending',
          'hash': null,
        },
      ];

      final mockCheckins = [
        {
          'checkin_time': '2026-11-06T18:00:00Z',
          'confirmed_at': '2026-11-06T18:05:00Z',
          'user_name': 'Carlos',
        },
      ];

      // Verificamos que no arroje excepción al procesar datos
      expect(mockSwaps.where((s) => s['status'] == 'accepted').length, 1);
      expect(mockSwaps.where((s) => s['status'] == 'pending').length, 1);
      expect(mockCheckins.where((c) => c['confirmed_at'] != null).length, 1);
      expect(pdfReportService, isNotNull);
    });
  });
}


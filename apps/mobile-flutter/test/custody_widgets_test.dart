import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/widgets/custody_swap_card.dart';
import 'package:coparenting_flutter/widgets/custody_checkin_card.dart';

void main() {
  group('CustodySwapCard Widget Tests', () {
    testWidgets('Muestra botones de respuesta al co-padre receptor', (WidgetTester tester) async {
      final mockSwap = {
        'id': 'swap-123',
        'requester_id': 'user-requester',
        'requester_name': 'María',
        'original_date': '2099-11-15',
        'proposed_date': '2026-11-22',
        'reason': 'Viaje laboral urgente',
        'status': 'pending',
        'expires_at': '2099-11-14T18:00:00Z',
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustodySwapCard(
              swap: mockSwap,
              currentUserId: 'user-receiver', // Receptor
              onActionCompleted: () {},
            ),
          ),
        ),
      );

      // Verificamos elementos del encabezado y fechas
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('María solicitó'), findsOneWidget);
      expect(find.text('DÍA ORIGINAL'), findsOneWidget);
      expect(find.text('CAMBIO PROPUESTO'), findsOneWidget);
      expect(find.text('Nota: "Viaje laboral urgente"'), findsOneWidget);

      // Verificamos botones de acción del receptor
      expect(find.text('Aprobar'), findsOneWidget);
      expect(find.text('Proponer un cambio'), findsOneWidget);
      expect(find.text('Rechazar'), findsOneWidget);
      expect(find.textContaining('Responder antes del'), findsOneWidget);
    });

    testWidgets('Muestra vista de espera y cancelar al co-padre solicitante', (WidgetTester tester) async {
      final mockSwap = {
        'id': 'swap-456',
        'requester_id': 'user-requester',
        'requester_name': 'Carlos',
        'original_date': '2026-11-18',
        'proposed_date': null,
        'reason': 'Cita médica escolar',
        'status': 'pending',
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustodySwapCard(
              swap: mockSwap,
              currentUserId: 'user-requester', // Solicitante
              onActionCompleted: () {},
            ),
          ),
        ),
      );

      expect(find.text('Tú solicitaste'), findsOneWidget);
      expect(find.text('Día libre'), findsOneWidget);
      expect(find.text('Esperando respuesta del otro progenitor'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Aceptar'), findsNothing);
    });
  });

  group('CustodyCheckinCard Widget Tests', () {
    testWidgets('Renderiza estado inicial para registrar llegada', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustodyCheckinCard(
              currentUserId: 'user-123',
            ),
          ),
        ),
      );

      await tester.pump();

      // Renderiza sin errores
      expect(find.byType(CustodyCheckinCard), findsOneWidget);
    });
  });
}


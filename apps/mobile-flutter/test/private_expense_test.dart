import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/services/notification_service.dart';
import 'package:coparenting_flutter/widgets/receipt_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final priv = <String, dynamic>{
    'amountMXN': 1,
    'splitPctA': 50,
    'paidByUserId': 'me',
    'status': 'pending',
    'approvalStatus': 'open',
    'isPrivate': true,
    'description': 'Secreto',
    'createdAt': '2026-01-01T00:00:00Z',
  };

  test('gasto privado no genera saldo ni cuenta como pendiente', () {
    final b = computeExpenseBalance([priv], 'me');
    expect(b['theyOwe'], 0.0);
    expect(b['iOwe'], 0.0);
    expect(b['pendingCount'], 0);
    expect(expenseCounts(priv), isFalse);
    expect(expenseOtherShare(priv), 0);
    expect(openExpenses([priv]), isEmpty);
  });

  test('la lista no dice que el otro debe un gasto privado', () {
    expect(expenseBreakdownLine(priv, isMine: true, isSettled: false),
        'Privado · no entra al balance');
    final shared = {...priv, 'isPrivate': false};
    expect(expenseBreakdownLine(shared, isMine: true, isSettled: false),
        startsWith('Te deben '));
  });

  test('gasto privado antiguo no alerta como deuda ni sin comprobante', () {
    final alerts = deriveAlerts(
      expenses: [priv],
      swaps: const [],
      myUserId: 'me',
      now: DateTime(2026, 3, 1),
    );
    expect(alerts.where((a) => a.kind == AlertKind.pendingOver7Days), isEmpty);
    expect(alerts.where((a) => a.kind == AlertKind.missingReceipt), isEmpty);
  });

  test('notificacion propia conjuga en segunda persona', () {
    expect(expenseNotificationBody('Tú', 'Uniforme', 5),
        'Tú registraste: Uniforme por \$5.00 MXN');
    expect(expenseNotificationBody('Ana', 'Uniforme', 5),
        'Ana registró: Uniforme por \$5.00 MXN');
    expect(diaryNotificationBody('Tú', 'Primer día'),
        'Tú compartiste: Primer día');
    expect(diaryNotificationBody('Ana', 'Primer día'),
        'Ana compartió: Primer día');
  });

  testWidgets('miniatura del comprobante expone etiqueta para lector de pantalla',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReceiptHero(
            familyId: 'fam-1',
            fileId: 'file-1',
            tokenOverride: 'test-token',
          ),
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel(kReceiptThumbnailLabel));
    expect(node.label, kReceiptThumbnailLabel);
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isImage, isTrue);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/screens/setup_assistant_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

void main() {
  final now = DateTime(2026, 11, 16, 12);

  group('categoria', () {
    test('gasto viejo sin categoria es otros', () {
      expect(expenseCategoryKey({'description': 'x'}), 'otros');
      expect(expenseCategoryKey({'category': null}), 'otros');
      expect(expenseCategoryKey({'category': 'inventada'}), 'otros');
    });
    test('lista fija de 7 categorias', () {
      expect(kExpenseCategories.map((c) => c.label), [
        'Colegiatura',
        'Salud',
        'Alimentación',
        'Ropa',
        'Transporte',
        'Actividades',
        'Otros',
      ]);
      expect(expenseCategoryKey({'category': 'salud'}), 'salud');
      expect(expenseCategoryLabel('salud'), 'Salud');
    });
  });

  group('fecha limite y vencido', () {
    test('pendiente con fecha pasada esta vencido', () {
      expect(
        isExpenseOverdue({'status': 'pending', 'dueDate': '2026-11-15'}, now),
        isTrue,
      );
    });
    test('hoy no esta vencido; sin fecha no; liquidado no', () {
      expect(
        isExpenseOverdue({'status': 'pending', 'dueDate': '2026-11-16'}, now),
        isFalse,
      );
      expect(isExpenseOverdue({'status': 'pending'}, now), isFalse);
      expect(
        isExpenseOverdue({'status': 'settled', 'dueDate': '2026-01-01'}, now),
        isFalse,
      );
    });
  });

  group('borrador local', () {
    final draft = ExpenseDraft(
      description: 'Uniformes',
      amountText: '350',
      childId: 'c1',
      splitPctA: 60,
      category: 'ropa',
      dueDate: '2026-12-01',
      updatedAt: DateTime(2026, 11, 16),
    );

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('guarda, carga y limpia', () async {
      await ExpenseDraftStore.save('f1', draft);
      final loaded = await ExpenseDraftStore.load('f1');
      expect(loaded!.description, 'Uniformes');
      expect(loaded.category, 'ropa');
      expect(loaded.splitPctA, 60);
      expect(loaded.dueDate, '2026-12-01');
      await ExpenseDraftStore.clear('f1');
      expect(await ExpenseDraftStore.load('f1'), isNull);
    });

    test('un borrador vacio no se guarda', () async {
      await ExpenseDraftStore.save('f1', draft);
      await ExpenseDraftStore.save(
        'f1',
        ExpenseDraft(
          description: ' ',
          amountText: '',
          childId: 'c1',
          splitPctA: 50,
          category: 'otros',
          dueDate: null,
          updatedAt: now,
        ),
      );
      expect(await ExpenseDraftStore.load('f1'), isNull);
    });
  });

  group('envio con retraso y Deshacer', () {
    testWidgets('envia tras 5 segundos', (tester) async {
      var sent = 0;
      final send = DelayedSend(action: () async => sent++);
      await tester.pump(const Duration(seconds: 4));
      expect(sent, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(sent, 1);
      expect(send.fired, isTrue);
      expect(send.cancel(), isFalse);
    });

    testWidgets('Deshacer a tiempo cancela el envio', (tester) async {
      var sent = 0;
      final send = DelayedSend(action: () async => sent++);
      await tester.pump(const Duration(seconds: 3));
      expect(send.cancel(), isTrue);
      await tester.pump(const Duration(seconds: 10));
      expect(sent, 0);
      expect(send.cancelled, isTrue);
    });
  });

  group('alertas derivadas', () {
    final old = now.subtract(const Duration(days: 9)).toIso8601String();
    final fresh = now.subtract(const Duration(days: 2)).toIso8601String();

    test('pendiente por mas de 7 dias', () {
      final alerts = deriveAlerts(
        expenses: [
          {
            'id': 'e1',
            'description': 'Colegiatura',
            'amountMXN': 1000,
            'status': 'pending',
            'createdAt': old,
            'paidByUserId': 'otro',
            'evidenceFileId': 'f',
          },
          {
            'id': 'e2',
            'description': 'Reciente',
            'amountMXN': 50,
            'status': 'pending',
            'createdAt': fresh,
            'paidByUserId': 'otro',
            'evidenceFileId': 'f',
          },
        ],
        swaps: [],
        myUserId: 'yo',
        now: now,
      );
      expect(alerts.length, 1);
      expect(alerts.single.kind, AlertKind.pendingOver7Days);
      expect(alerts.single.actions, [AlertAction.settle]);
      expect(alerts.single.comparison, isNotEmpty);
    });

    test('gasto sin comprobante: adjuntar si es mio, solicitar si no', () {
      final alerts = deriveAlerts(
        expenses: [
          {
            'id': 'e1',
            'description': 'Mio',
            'amountMXN': 10,
            'status': 'pending',
            'createdAt': fresh,
            'paidByUserId': 'yo',
          },
          {
            'id': 'e2',
            'description': 'Suyo',
            'amountMXN': 10,
            'status': 'pending',
            'createdAt': fresh,
            'paidByUserId': 'otro',
          },
        ],
        swaps: [],
        myUserId: 'yo',
        now: now,
      );
      expect(alerts.map((a) => a.kind), everyElement(AlertKind.missingReceipt));
      expect(alerts[0].actions, [AlertAction.attachReceipt]);
      expect(alerts[1].actions, [AlertAction.requestReceipt]);
    });

    test('intercambio acordado para manana', () {
      final alerts = deriveAlerts(
        expenses: [],
        swaps: [
          {
            'status': 'accepted',
            'original_date': '2026-11-17',
            'proposed_date': '2026-11-20',
          },
          {'status': 'pending', 'original_date': '2026-11-17'},
          {'status': 'accepted', 'original_date': '2026-11-25'},
        ],
        myUserId: 'yo',
        now: now,
      );
      expect(alerts.length, 1);
      expect(alerts.single.kind, AlertKind.swapTomorrow);
    });

    test('liquidados no generan alertas', () {
      final alerts = deriveAlerts(
        expenses: [
          {
            'status': 'settled',
            'createdAt': old,
            'amountMXN': 5,
            'paidByUserId': 'otro',
          },
        ],
        swaps: [],
        myUserId: 'yo',
        now: now,
      );
      expect(alerts, isEmpty);
    });
  });

  group('asistente post-registro', () {
    testWidgets('3 pasos (personalizacion, hijo/a, custodia); sin paso de plan', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const SetupAssistantScreen()),
      );
      await tester.pump();
      expect(find.text('Paso 1 de 3'), findsOneWidget);
      expect(find.text('Cuéntanos un poco'), findsOneWidget);
      expect(find.text('Omitir todo'), findsNothing);

      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 2 de 3'), findsOneWidget);
      expect(find.text('Tu hijo/a'), findsOneWidget);

      await tester.tap(find.text('Omitir este paso'));
      await tester.pump();
      expect(find.text('Paso 3 de 3'), findsOneWidget);
      expect(find.text('Configurar custodia'), findsOneWidget);
      expect(find.text('Tu plan'), findsNothing);
      expect(find.text('Omitir y entrar'), findsOneWidget);
    });
  });
}

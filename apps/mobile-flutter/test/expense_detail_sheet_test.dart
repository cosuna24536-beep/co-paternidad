import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/models/expense_reminder.dart';
import 'package:coparenting_flutter/screens/expenses_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/expense_detail_sheet.dart';
import 'package:coparenting_flutter/widgets/status_badge.dart';

final _navKey = GlobalKey<NavigatorState>();

Widget _app(Widget home) => MaterialApp(
  navigatorKey: _navKey,
  theme: AppTheme.lightTheme,
  builder: (context, child) => DemoShell(navigatorKey: _navKey, child: child),
  home: home,
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

Future<void> _openList(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(tester.view.reset);
  DemoMode.instance.enter();
  await tester.pumpWidget(
    _app(const MainScreen(screensOverride: [ExpensesScreen()])),
  );
  await _settle(tester);
  await tester.tap(find.text('Lista').first);
  await _settle(tester);
}

Future<void> _tapExpense(WidgetTester tester, String title) async {
  final f = find.text(title).first;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await _settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({'cpmx_onboarding_tour_seen': true});
    FlutterSecureStorage.setMockInitialValues({});
    authService.debugSetSession(
      User(id: 'real-user', email: 'real@correo.test', displayName: 'Real'),
      'real-family',
    );
    DemoMode.instance.exit();
    DemoStore.instance.debugResetMemory();
  });

  tearDown(() {
    DemoMode.instance.exit();
    DemoMode.instance.onBlocked = null;
    DemoStore.instance.debugResetMemory();
    authService.debugSetSession(null, null);
  });

  group('Hoja de gasto (lista real con datos demo)', () {
    testWidgets('tocar un gasto abre hoja con mitad, quien pago, fecha y estado',
        (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Colegiatura del mes');

      expect(find.byKey(const Key('expense-sheet-title')), findsOneWidget);
      expect(find.text('Detalle del gasto'), findsNothing,
          reason: 'la pagina completa no se abre sola');
      expect(find.byKey(const Key('expense-sheet-amount')), findsOneWidget);
      expect(find.text('Tu parte (50%)'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('expense-sheet-share'))).data,
        contains('1,600.00'),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('expense-sheet-payer'))).data,
        isNotEmpty,
      );
      expect(find.byKey(const Key('expense-sheet-date')), findsOneWidget);
      expect(find.text('No registrada'), findsNothing);
      expect(
        tester
            .widget<StatusBadge>(find.byKey(const Key('expense-sheet-status')))
            .label,
        'Aprobado',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin comprobante: texto factual', (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Colegiatura del mes');
      expect(find.byKey(const Key('expense-sheet-no-receipt')), findsOneWidget);
      expect(find.text('Sin comprobante'), findsOneWidget);
      expect(find.byKey(const Key('expense-sheet-receipt')), findsNothing);
    });

    testWidgets('recordatorio NO aparece en gasto ajeno', (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Colegiatura del mes');
      expect(find.byKey(const Key('expense-sheet-reminder')), findsNothing);
    });

    testWidgets('recordatorio NO aparece en gasto propio ya pagado',
        (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Transporte escolar');
      expect(find.byKey(const Key('expense-sheet-title')), findsOneWidget);
      expect(find.byKey(const Key('expense-sheet-reminder')), findsNothing);
      expect(
        tester
            .widget<StatusBadge>(find.byKey(const Key('expense-sheet-status')))
            .label,
        'Pagado',
      );
    });

    testWidgets('recordatorio aparece en gasto propio con deuda y demo lo bloquea',
        (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Consulta con la pediatra');
      final btn = find.byKey(const Key('expense-sheet-reminder'));
      expect(btn, findsOneWidget);
      expect(find.text('Parte del otro (50%)'), findsOneWidget);

      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await _settle(tester);
      // Demo: gate de cuenta, no se abre la hoja BIFF ni se envia nada.
      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
      expect(find.byKey(const Key('reminder-text')), findsNothing);
      expect(find.byKey(const Key('expense-sheet-title')), findsNothing);
    });

    testWidgets('Ver detalle completo abre la pagina de detalle sin errores',
        (tester) async {
      await _openList(tester);
      await _tapExpense(tester, 'Colegiatura del mes');
      await tester.tap(find.byKey(const Key('expense-sheet-full-detail')));
      await _settle(tester);

      expect(find.byKey(const Key('expense-sheet-title')), findsNothing);
      expect(find.text('Detalle del gasto'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Cerrar el detalle regresa a la lista sin error de Hero duplicado.
      await tester.tap(find.byTooltip('Cerrar'));
      await _settle(tester);
      expect(find.text('Detalle del gasto'), findsNothing);
      expect(find.text('Colegiatura del mes'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cerrar con X o tocando fuera conserva lista y scroll',
        (tester) async {
      await _openList(tester);
      final scrollable = find
          .ancestor(
            of: find.text('Colegiatura del mes').first,
            matching: find.byType(Scrollable),
          )
          .first;
      double offset() => tester.state<ScrollableState>(scrollable).position.pixels;

      await tester.drag(scrollable, const Offset(0, -150));
      await _settle(tester);

      await _tapExpense(tester, 'Consulta con la pediatra');
      expect(find.byKey(const Key('expense-sheet-title')), findsOneWidget);
      final before = offset(); // posicion con la hoja abierta
      await tester.tap(find.byKey(const Key('expense-sheet-close')));
      await _settle(tester);
      expect(find.byKey(const Key('expense-sheet-title')), findsNothing);
      expect(offset(), before);

      await tester.tap(find.text('Consulta con la pediatra').first);
      await _settle(tester);
      expect(find.byKey(const Key('expense-sheet-title')), findsOneWidget);
      await tester.tapAt(const Offset(200, 140)); // barrera
      await _settle(tester);
      expect(find.byKey(const Key('expense-sheet-title')), findsNothing);
      expect(offset(), before);
      expect(find.text('Detalle del gasto'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: titulo es encabezado y cerrar tiene etiqueta',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _openList(tester);
      await _tapExpense(tester, 'Colegiatura del mes');
      final sem = tester.getSemantics(find.byKey(const Key('expense-sheet-title')));
      expect(sem.getSemanticsData().flagsCollection.isHeader, isTrue);
      expect(find.byTooltip('Cerrar'), findsWidgets);
      handle.dispose();
    });

    testWidgets('reducir movimiento: la hoja aparece sin animacion',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _openList(tester);
      final f = find.text('Colegiatura del mes').first;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pump(); // tap
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      final top = tester.getTopLeft(find.byKey(const Key('expense-sheet-title')));
      expect(top.dy, lessThan(915 - 100), reason: 'ya en su posicion final');
    });
  });

  group('Cuerpo de la hoja (cuenta real simulada)', () {
    Widget host(ExpenseSheetData d, void Function(ExpenseSheetAction?) onRes) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async =>
                    onRes(await showExpenseDetailSheet(ctx, data: d)),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
    }

    final base = ExpenseSheetData(
      title: 'Libros',
      amount: r'$500.00',
      shareLabel: 'Parte del otro (50%)',
      shareValue: r'$250.00 MXN',
      paidBy: 'Tú',
      purchaseDate: '2026-12-01',
      statusLabel: 'Abierto',
      statusTone: BadgeTone.warning,
      hasReceipt: true,
      canRemind: true,
      lastReminder: DateTime(2026, 12, 10),
    );

    testWidgets('con comprobante, recordatorio y ultimo recordatorio',
        (tester) async {
      ExpenseSheetAction? res;
      await tester.pumpWidget(host(base, (r) => res = r));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      expect(find.text('2026-12-01'), findsOneWidget);
      expect(find.text('Adjunto · Ver'), findsOneWidget);
      expect(find.text('Sin comprobante'), findsNothing);
      expect(find.text('Último recordatorio: 10/12/2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('expense-sheet-reminder')));
      await tester.pumpAndSettle();
      expect(res, ExpenseSheetAction.reminder);
    });

    testWidgets('acceso al comprobante abre el detalle completo',
        (tester) async {
      ExpenseSheetAction? res;
      await tester.pumpWidget(host(base, (r) => res = r));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expense-sheet-receipt')));
      await tester.pumpAndSettle();
      expect(res, ExpenseSheetAction.fullDetail);
    });

    testWidgets('cerrar con X devuelve null', (tester) async {
      var called = false;
      ExpenseSheetAction? res = ExpenseSheetAction.reminder;
      await tester.pumpWidget(host(base, (r) {
        called = true;
        res = r;
      }));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expense-sheet-close')));
      await tester.pumpAndSettle();
      expect(called, isTrue);
      expect(res, isNull);
    });
  });

  group('expenseBadgeSpec (misma regla que la tarjeta)', () {
    final now = DateTime(2026, 12, 21);
    test('privado, rechazado, sugerido, aprobado, pagado, vencido, abierto', () {
      expect(expenseBadgeSpec({'isPrivate': true}, now).label, 'Privado');
      expect(
        expenseBadgeSpec({'approvalStatus': 'rejected'}, now).tone,
        BadgeTone.danger,
      );
      expect(
        expenseBadgeSpec({'approvalStatus': 'suggested'}, now).label,
        'Sugerido',
      );
      expect(
        expenseBadgeSpec({'approvalStatus': 'approved'}, now).label,
        'Aprobado',
      );
      expect(expenseBadgeSpec({'status': 'settled'}, now).label, 'Pagado');
      expect(
        expenseBadgeSpec({'dueDate': '2026-12-01'}, now).label,
        'Vencido',
      );
      expect(expenseBadgeSpec({'approvalStatus': 'open'}, now).label, 'Abierto');
    });
  });

  test('canSendExpenseReminder sigue exigiendo propio, abierto y con deuda', () {
    final e = {'amountMXN': 100, 'approvalStatus': 'open'};
    expect(canSendExpenseReminder(e, isMine: true), isTrue);
    expect(canSendExpenseReminder(e, isMine: false), isFalse);
    expect(
      canSendExpenseReminder({...e, 'isPrivate': true}, isMine: true),
      isFalse,
    );
  });
}

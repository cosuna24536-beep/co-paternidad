import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/demo/demo_backend.dart';
import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/screens/calendar_screen.dart';
import 'package:coparenting_flutter/screens/dashboard_screen.dart';
import 'package:coparenting_flutter/screens/diary_screen.dart';
import 'package:coparenting_flutter/screens/expenses_screen.dart';
import 'package:coparenting_flutter/screens/login_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/messages_screen.dart';
import 'package:coparenting_flutter/screens/onboarding_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/services/api_client.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/services/family_service.dart';
import 'package:coparenting_flutter/services/offline_cache_service.dart';
import 'package:coparenting_flutter/services/onboarding_service.dart';
import 'package:coparenting_flutter/services/personalization_service.dart';
import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/coach_mark.dart';

const _tokenKey = 'coparentingmx.api.authToken';
const _realToken = 'token-real-que-no-se-debe-tocar';

final _navKey = GlobalKey<NavigatorState>();

Widget _app(Widget home) {
  return MaterialApp(
    navigatorKey: _navKey,
    theme: AppTheme.lightTheme,
    builder: (context, child) =>
        DemoShell(navigatorKey: _navKey, child: child),
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'cpmx_onboarding_tour_seen': true,
      'cpmx_cache_expenses_real-family': '{"timestamp":1,"data":[]}',
    });
    FlutterSecureStorage.setMockInitialValues({_tokenKey: _realToken});
    authService.debugSetSession(
      User(id: 'real-user', email: 'real@correo.test', displayName: 'Real'),
      'real-family',
    );
    DemoMode.instance.exit();
  });

  tearDown(() {
    DemoMode.instance.exit();
    DemoMode.instance.onBlocked = null;
    authService.debugSetSession(null, null);
  });

  group('Datos demo', () {
    test('son coherentes y no usan nombres reales', () {
      final b = DemoBackend(now: () => DateTime(2026, 12, 20));
      final family = b.family();
      expect((family['children'] as List).length, 2);
      expect((family['members'] as List).length, 2);

      final expenses = b.expenses();
      final balance = computeExpenseBalance(expenses, DemoMode.meId);
      expect(balance['totalCount'], expenses.length);
      expect(
        (balance['theyOwe'] as double) + (balance['iOwe'] as double),
        greaterThan(0),
      );

      final everything = jsonEncode([
        family,
        expenses,
        b.events(),
        b.chat(),
        b.diary(),
        b.custody(),
        b.activity(),
      ]).toLowerCase();
      for (final forbidden in [
        'cesar',
        'alina',
        'sofia',
        'sofía',
        'mateo',
        'mariana',
        'carlos',
        'reviewer',
        'caalisolutions',
      ]) {
        expect(everything.contains(forbidden), isFalse, reason: forbidden);
      }
    });

    test('las fechas siguen a "hoy"', () {
      final a = DemoBackend(now: () => DateTime(2026, 1, 10)).events();
      final b = DemoBackend(now: () => DateTime(2026, 6, 10)).events();
      expect(a.first['date'], isNot(b.first['date']));
    });
  });

  group('Aislamiento (sin backend, sin tocar sesion real)', () {
    test('GET se sirve local y escritura se bloquea sin red', () async {
      DemoMode.instance.enter();
      final blockedSignals = <String>[];
      DemoMode.instance.onBlocked = blockedSignals.add;

      final res = await ApiClient.request(
        '/families/${DemoMode.familyId}/core/expenses',
      );
      expect((res['items'] as List), isNotEmpty);
      expect(DemoMode.instance.servedReads, 1);

      await expectLater(
        ApiClient.request(
          '/families/${DemoMode.familyId}/invites',
          method: 'POST',
          body: {'email': 'x@x.test'},
        ),
        throwsA(isA<DemoBlockedException>()),
      );
      expect(DemoMode.instance.blockedWrites, 1);
      expect(blockedSignals, hasLength(1));

      await expectLater(
        ApiClient.uploadFile(
          '/families/${DemoMode.familyId}/files',
          folder: 'x',
          bytes: [1],
          filename: 'a.png',
        ),
        throwsA(isA<DemoBlockedException>()),
      );
      expect(DemoMode.instance.blockedWrites, 2);
    });

    test('familyService escribe => false, nada llega a ningun lado', () async {
      DemoMode.instance.enter();
      DemoMode.instance.onBlocked = (_) {};
      // Acciones que siguen pidiendo cuenta (revisar gasto, pedir comprobante).
      final ok = await familyService.reviewExpense('demo-exp-4', approve: true);
      expect(ok, isFalse);
      final sent = await familyService.requestExpenseReceipt('demo-exp-4');
      expect(sent, isFalse);
      expect(DemoMode.instance.blockedWrites, 2);
      // Lecturas via el servicio real, con datos demo.
      final expenses = await familyService.fetchExpenses();
      expect(expenses.length, greaterThanOrEqualTo(4));
      final children = await familyService.fetchChildren();
      expect(children.map((c) => c['displayName']), ['Emilia', 'Leo']);
    });

    test('token y sesion real intactos al entrar y al salir', () async {
      expect(authService.currentUser?.id, 'real-user');
      expect(await ApiClient.getToken(), _realToken);

      DemoMode.instance.enter();
      expect(authService.currentUser?.id, DemoMode.meId);
      expect(authService.activeFamilyId, DemoMode.familyId);
      // En demo nunca se expone el token real.
      expect(await ApiClient.getToken(), isNull);
      // signOut en demo no cierra la sesion real.
      await authService.signOut();
      expect(authService.currentUser?.id, DemoMode.meId);

      DemoMode.instance.exit();
      expect(authService.currentUser?.id, 'real-user');
      expect(authService.activeFamilyId, 'real-family');
      expect(await ApiClient.getToken(), _realToken);
    });

    test('no persiste banderas, cache, cola ni borradores', () async {
      final prefs = await SharedPreferences.getInstance();
      final before = Map.fromEntries(
        prefs.getKeys().map((k) => MapEntry(k, prefs.get(k))),
      );

      DemoMode.instance.enter();
      await onboardingService.markCoachSeen('calendar');
      await onboardingService.markInviteSent(familyId: DemoMode.familyId);
      await onboardingService.setFirstStepsDismissed(
        true,
        userId: DemoMode.meId,
      );
      expect(await onboardingService.hasSeenCoach('calendar'), isFalse);
      await personalizationService.save(
        const Personalization(
          role: UserRole.mama,
          childrenCount: 2,
          goal: FirstGoal.gastos,
        ),
        userId: DemoMode.meId,
      );
      await personalizationService.markStepDone(userId: DemoMode.meId);
      await ExpenseDraftStore.save(
        DemoMode.familyId,
        ExpenseDraft(
          description: 'borrador demo',
          amountText: '100',
          childId: DemoMode.childEmiliaId,
          splitPctA: 50,
          category: 'otros',
          dueDate: null,
          updatedAt: DateTime(2026, 12, 20),
        ),
      );
      await offlineCache.set('expenses_${DemoMode.familyId}', [1, 2]);
      await offlineCache.enqueueMutation(
        action: 'create_expense',
        payload: {'a': 1},
      );
      expect(await offlineCache.get('expenses_${DemoMode.familyId}'), isNull);
      expect(await offlineCache.getPendingMutations(), isEmpty);
      DemoMode.instance.exit();

      final prefs2 = await SharedPreferences.getInstance();
      final after = Map.fromEntries(
        prefs2.getKeys().map((k) => MapEntry(k, prefs2.get(k))),
      );
      expect(after, before);
    });
  });

  group('UI del demo', () {
    testWidgets('login ofrece «Probar sin cuenta» como accion secundaria', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const LoginScreen()));
      await tester.pumpAndSettle();

      final demo = find.byKey(const Key('login-demo-entry'));
      expect(demo, findsOneWidget);
      expect(find.text('Probar sin cuenta'), findsOneWidget);
      // Sigue existiendo Crear cuenta y no hay banner fuera del demo.
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('Modo demo · datos de ejemplo'), findsNothing);
      // Secundaria: es un TextButton, no un boton relleno.
      expect(tester.widget(demo), isA<TextButton>());
    });

    testWidgets('onboarding ofrece la entrada solo en la ultima lamina', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const OnboardingScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('onboarding-demo-entry')), findsNothing);

      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Comienza gratis'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-demo-entry')), findsOneWidget);
    });

    testWidgets('banner visible, escritura pide crear cuenta y no guarda', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();

      expect(find.text('Modo demo · datos de ejemplo'), findsOneWidget);
      expect(find.text('Salir del demo'), findsOneWidget);

      // Accion de escritura real a traves del servicio.
      late Future<bool> write;
      await tester.runAsync(() async {
        write = familyService.reviewExpense('demo-exp-4', approve: true);
        expect(await write, isFalse);
      });
      await tester.pumpAndSettle();

      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('Seguir en el demo'), findsOneWidget);
      expect(DemoMode.instance.blockedWrites, 1);

      // Seguir en el demo: cierra la hoja y el demo continua.
      await tester.tap(find.text('Seguir en el demo'));
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsNothing);
      expect(DemoMode.instance.active, isTrue);
      expect(find.text('Modo demo · datos de ejemplo'), findsOneWidget);
    });

    testWidgets('una entrada gateada (IA/perfil/ajustes) abre la hoja', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      expect(DemoMode.instance.gate('ai'), isFalse); // fuera del demo no bloquea
      DemoMode.instance.enter();
      await tester.pump();
      expect(DemoMode.instance.gate('ai'), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
    });

    testWidgets('Salir del demo regresa a login y restaura la sesion', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();

      await tester.runAsync(() async {
        await tester.tap(find.text('Salir del demo'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(DemoMode.instance.active, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Modo demo · datos de ejemplo'), findsNothing);
      expect(authService.currentUser?.id, 'real-user');
    });

    testWidgets('sin tour visto, salir regresa al onboarding', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.text('Salir del demo'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
    });

    testWidgets('Crear cuenta sale del demo y abre el registro real', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();
      DemoMode.instance.gate('invite');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();

      expect(DemoMode.instance.active, isFalse);
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.text('Modo demo · datos de ejemplo'), findsNothing);
      expect(authService.currentUser?.id, 'real-user');
    });

    testWidgets('coach marks no se disparan en demo ni marcan banderas', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (ctx) => TextButton(
              onPressed: () => CoachMarks.maybeShow(
                ctx,
                section: CoachMarks.calendar,
                message: 'Toca + para programar',
              ),
              child: const Text('probar coach'),
            ),
          ),
        ),
      );
      DemoMode.instance.enter();
      await tester.pump();
      await tester.runAsync(() async {
        final ctx = tester.element(find.text('probar coach'));
        final shown = await CoachMarks.maybeShow(
          ctx,
          section: CoachMarks.calendar,
          message: 'Toca + para programar',
        );
        expect(shown, isFalse);
      });
      DemoMode.instance.exit();
      expect(await onboardingService.hasSeenCoach(CoachMarks.calendar), isFalse);
    });
  });

  group('Secciones demo renderizan datos ficticios', () {
    Future<void> settleAsync(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('Inicio, Calendario, Gastos y Mensajes renderizan datos demo', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoMode.instance.enter();
      await tester.pumpWidget(
        _app(
          const MainScreen(
            screensOverride: [
              DashboardScreen(),
              CalendarScreen(),
              ExpensesScreen(),
              MessagesScreen(),
            ],
          ),
        ),
      );
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      expect(DemoMode.instance.active, isTrue);
      expect(find.text('Modo demo · datos de ejemplo'), findsOneWidget);
      // Inicio: saludo y checklist con la familia ficticia.
      expect(find.text('Hola, Valeria'), findsOneWidget);
      expect(find.text('Emilia'), findsWidgets);
      expect(find.text('Leo'), findsWidgets);

      // Calendario: pestaña Lista muestra eventos demo.
      await tester.tap(find.text('Calendario'));
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.tap(find.text('Lista'));
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining('Junta de padres'), findsWidgets);

      // Gastos: pestaña Lista muestra gastos demo.
      await tester.tap(find.text('Gastos'));
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining('Balance'), findsWidgets);
      await tester.tap(find.text('Lista'));
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining('Colegiatura'), findsWidgets);

      // Mensajes: chat familiar con Diego.
      await tester.tap(find.text('Mensajes'));
      await tester.pump();
      await settleAsync(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining('Chat Familiar'), findsWidgets);
      expect(find.textContaining('Diego'), findsWidgets);
      expect(find.textContaining('Lo reviso hoy'), findsWidgets);

      // Nada de datos ficticios se persiste ni sale del demo.
      DemoMode.instance.exit();
      expect(DemoMode.instance.active, isFalse);
    });

    testWidgets('Diario muestra recuerdos demo y el CTA abre la hoja de recuerdo', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoMode.instance.enter();
      await tester.pumpWidget(_app(const DiaryScreen()));
      await tester.pump();
      await settleAsync(tester);

      expect(find.textContaining('Aprendió a nadar'), findsOneWidget);
      // Los encabezados de mes alargan la lista: se baja mas.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('pizza casera'), findsWidgets);

      // Demo editable: el CTA abre la hoja para escribir un recuerdo local.
      await tester.tap(find.byKey(const Key('diary-new-post-cta')));
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsNothing);
      expect(DemoMode.instance.blockedWrites, 0);
      expect(DemoMode.instance.active, isTrue);
      DemoMode.instance.exit();
    });

    testWidgets('IA en demo: acción real pide cuenta y no abre la pantalla', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      late BuildContext homeCtx;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (ctx) {
              homeCtx = ctx;
              return const Scaffold(body: Text('Inicio demo'));
            },
          ),
        ),
      );
      DemoMode.instance.enter();
      await tester.pump();

      await MainScreen.openAi(homeCtx);
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
      expect(find.text('Seguir en el demo'), findsOneWidget);
      expect(DemoMode.instance.blockedWrites, 1);
      DemoMode.instance.exit();
    });
  });
}

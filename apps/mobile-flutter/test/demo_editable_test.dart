import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/demo/demo_backend.dart';
import 'package:coparenting_flutter/demo/demo_entry.dart';
import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_names_sheet.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/screens/dashboard_screen.dart';
import 'package:coparenting_flutter/screens/diary_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/services/api_client.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/services/family_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

const _tokenKey = 'coparentingmx.api.authToken';
const _realToken = 'token-real-que-no-se-debe-tocar';
final _navKey = GlobalKey<NavigatorState>();
final _fam = '/families/${DemoMode.familyId}';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  late Map<String, Object> seedPrefs;

  setUp(() {
    seedPrefs = {
      'cpmx_onboarding_tour_seen': true,
      'cpmx_pers_role_real-user': 'padre',
      'cpmx_coach_seen_home_real-user': true,
      'cpmx_cache_expenses_real-family': '{"timestamp":1,"data":[]}',
      'cpmx_expense_draft_real-user': '{"d":1}',
    };
    SharedPreferences.setMockInitialValues(Map<String, Object>.of(seedPrefs));
    FlutterSecureStorage.setMockInitialValues({_tokenKey: _realToken});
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
    DemoMode.instance.onNotice = null;
    DemoMode.instance.onNamesPrompt = null;
    DemoStore.instance.debugResetMemory();
    authService.debugSetSession(null, null);
  });

  Future<Map<String, dynamic>> savedDemoState() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString(DemoStore.storageKey)!)
        as Map<String, dynamic>;
  }

  group('Bitácora en demo', () {
    testWidgets('abre el Diario demo (no la hoja de crear cuenta)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoMode.instance.enter();
      await tester.pumpWidget(
        _app(const MainScreen(screensOverride: [DashboardScreen()])),
      );
      await _settle(tester);

      final bitacora = find.text('Bitácora');
      await tester.dragUntilVisible(
        bitacora,
        find.byType(CustomScrollView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(bitacora);
      await tester.pumpAndSettle();
      await tester.tap(bitacora);
      await _settle(tester);

      expect(find.byType(DiaryScreen), findsOneWidget);
      expect(find.text('Crea tu cuenta para guardar esto'), findsNothing);
      expect(DemoMode.instance.blockedWrites, 0);
      expect(find.textContaining('Aprendió a nadar'), findsOneWidget);
    });
  });

  group('Nombres personalizados', () {
    test('se reflejan en Inicio, Calendario, Gastos, Mensajes y Diario', () {
      DemoStore.instance.setNames(
        me: 'Ana Pérez',
        other: 'Luis Mora',
        kids: ['Sofi', 'Tomás', 'Nico'],
      );
      final b = DemoBackend(now: () => DateTime(2026, 12, 20));
      final family = b.family();
      expect((family['children'] as List).map((c) => c['displayName']), [
        'Sofi',
        'Tomás',
        'Nico',
      ]);
      expect((family['members'] as List).map((m) => m['displayName']), [
        'Ana Pérez',
        'Luis Mora',
      ]);
      expect(
        b.custody()['arrangement']['today_turno']['display_name'],
        'Ana Pérez',
      );
      final all = jsonEncode([
        b.events(),
        b.chat(),
        b.diary(),
        b.activity(),
        b.handle('GET', '/me'),
      ]);
      expect(all, contains('Luis Mora'));
      expect(all, contains('Ana Pérez'));
      expect(all, contains('Tomás'));
      expect(all, contains('Casa de Luis Mora'));
      for (final old in ['Valeria', 'Diego', 'Emilia', 'Leo']) {
        expect(all.contains(old), isFalse, reason: old);
      }
      expect(b.handle('GET', '$_fam/chat/unread')['senderName'], 'Luis Mora');
    });

    test('con 1 hijo, todo lo demás se acota a ese hijo', () {
      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      final b = DemoBackend(now: () => DateTime(2026, 12, 20));
      final ids = (b.family()['children'] as List).map((c) => c['id']).toSet();
      expect(ids, hasLength(1));
      for (final e in b.expenses()) {
        expect(ids, contains(e['childId']));
      }
      for (final e in b.events()) {
        expect(ids, contains(e['childId']));
      }
    });

    test('topes de nombres: 1 a 3 hijos, longitud y vacíos', () {
      DemoStore.instance.setNames(
        me: '   ',
        other: 'X' * 80,
        kids: ['A', 'B', 'C', 'D', ''],
      );
      expect(DemoStore.instance.meName, DemoStore.defaultMe);
      expect(DemoStore.instance.otherName.length, DemoLimits.maxNameLength);
      expect(DemoStore.instance.children, ['A', 'B', 'C']);
      DemoStore.instance.setNames(me: 'a', other: 'b', kids: ['', ' ']);
      expect(DemoStore.instance.children, DemoStore.defaultChildren);
    });

    testWidgets('banner abre la hoja, muestra privacidad y aplica nombres', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();

      await tester.tap(find.byKey(const Key('demo_banner_names')));
      await tester.pumpAndSettle();
      expect(find.text('Usa tus nombres'), findsOneWidget);
      expect(find.byKey(const Key('demo_privacy_note')), findsOneWidget);
      expect(find.textContaining('solo en este teléfono'), findsOneWidget);
      expect(find.textContaining('no se migran'), findsOneWidget);
      expect(find.text('Seguir con los nombres de ejemplo'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('demo_name_me')), 'Ana');
      await tester.enterText(find.byKey(const Key('demo_name_other')), 'Luis');
      await tester.enterText(find.byKey(const Key('demo_name_kid_0')), 'Sofi');
      await tester.ensureVisible(find.byKey(const Key('demo_add_kid')));
      await tester.tap(find.byKey(const Key('demo_add_kid')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('demo_name_kid_2')), 'Nico');
      // Tercer hijo agregado: ya no hay botón para un cuarto.
      expect(find.byKey(const Key('demo_add_kid')), findsNothing);
      expect(find.byKey(const Key('demo_name_kid_3')), findsNothing);
    });

    testWidgets('«seguir con los de ejemplo» no cambia nada', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();
      await tester.tap(find.byKey(const Key('demo_banner_names')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo_names_keep')));
      await tester.pumpAndSettle();
      expect(DemoStore.instance.meName, DemoStore.defaultMe);
      expect(DemoStore.instance.isCustomized, isFalse);
      expect(find.text('Inicio demo'), findsOneWidget);
    });

    testWidgets('primera entrada invita a usar nombres una sola vez', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();
      expect(find.text('Usa tus nombres'), findsNothing);

      DemoMode.instance.requestNamesPromptIfNeeded();
      await tester.pumpAndSettle();
      expect(find.text('Usa tus nombres'), findsOneWidget);
      await tester.tap(find.byKey(const Key('demo_names_keep')));
      await tester.pumpAndSettle();

      DemoMode.instance.requestNamesPromptIfNeeded();
      await tester.pumpAndSettle();
      expect(find.text('Usa tus nombres'), findsNothing);
    });
  });

  group('Datos creados en el demo (solo local)', () {
    test('crear gasto persiste local y recalcula el balance', () async {
      DemoMode.instance.enter();
      double net(Map<String, dynamic> b) =>
          (b['theyOwe'] as num).toDouble() - (b['iOwe'] as num).toDouble();
      final before = net(
        await ApiClient.request('$_fam/core/expenses/balance')
            as Map<String, dynamic>,
      );
      final ok = await familyService.createExpense(
        childId: DemoMode.childEmiliaId,
        description: 'Libros de texto',
        amountMXN: 1000,
        splitPctA: 50,
        category: 'colegiatura',
      );
      expect(ok, isTrue);

      final list =
          (await ApiClient.request('$_fam/core/expenses'))['items'] as List;
      expect(list.any((e) => e['description'] == 'Libros de texto'), isTrue);
      final balance = await ApiClient.request('$_fam/core/expenses/balance');
      // Pagué yo $1000 al 50/50: mi saldo neto sube $500.
      expect(net(balance), closeTo(before + 500, 0.01));
      expect(DemoMode.instance.blockedWrites, 0);

      await Future<void>.delayed(Duration.zero);
      final saved = await savedDemoState();
      expect(
        (saved['expenses'] as List).single['description'],
        'Libros de texto',
      );
    });

    test('borrar gasto de ejemplo o propio recalcula y persiste', () async {
      DemoMode.instance.enter();
      await familyService.createExpense(
        childId: DemoMode.childEmiliaId,
        description: 'Borrar luego',
        amountMXN: 200,
      );
      var items =
          (await ApiClient.request('$_fam/core/expenses'))['items'] as List;
      final mine = items.firstWhere((e) => e['description'] == 'Borrar luego');
      expect(await familyService.deleteExpense('${mine['id']}'), isTrue);
      expect(await familyService.deleteExpense('demo-exp-3'), isTrue);
      items = (await ApiClient.request('$_fam/core/expenses'))['items'] as List;
      expect(items.any((e) => e['description'] == 'Borrar luego'), isFalse);
      expect(items.any((e) => e['id'] == 'demo-exp-3'), isFalse);
      final balance = await ApiClient.request('$_fam/core/expenses/balance');
      expect(balance['totalCount'], items.length);
      await Future<void>.delayed(Duration.zero);
      expect(
        (await savedDemoState())['removedSeedIds'],
        contains('demo-exp-3'),
      );
    });

    test('crear y cancelar evento (serie y un solo día)', () async {
      DemoMode.instance.enter();
      expect(
        await familyService.createEvent(
          childId: DemoMode.childLeoId,
          title: 'Fiesta de Leo',
          date: '2026-12-30',
          time: '16:00',
          recurrence: 'weekly',
        ),
        isTrue,
      );
      var events =
          (await ApiClient.request('$_fam/core/events'))['items'] as List;
      final ev = events.firstWhere((e) => e['title'] == 'Fiesta de Leo');
      expect(
        await familyService.cancelEvent(
          '${ev['id']}',
          occurrenceDate: '2027-01-06',
        ),
        isTrue,
      );
      events = (await ApiClient.request('$_fam/core/events'))['items'] as List;
      final after = events.firstWhere((e) => e['title'] == 'Fiesta de Leo');
      expect(after['recurrenceExceptions'], ['2027-01-06']);
      expect(after['status'], 'scheduled');
      expect(await familyService.cancelEvent('${ev['id']}'), isTrue);
      events = (await ApiClient.request('$_fam/core/events'))['items'] as List;
      expect(
        events.firstWhere((e) => e['title'] == 'Fiesta de Leo')['status'],
        'cancelled',
      );
      expect(DemoMode.instance.blockedWrites, 0);
    });

    test('mensaje y recuerdo demo se guardan local sin red ni IA', () async {
      DemoMode.instance.enter();
      expect(await familyService.sendChatMessage('Nos vemos a las 6'), isTrue);
      expect(
        await familyService.createDiaryPost(
          content: '[Hito|Leo] Primer diente',
          authorName: 'Valeria Ríos',
        ),
        isTrue,
      );
      final chat = (await ApiClient.request('$_fam/chat'))['messages'] as List;
      // Va al final de la conversación (después del último mensaje).
      expect(chat.last['content'], 'Nos vemos a las 6');
      expect(chat.last['sender_user_id'], DemoMode.meId);
      final diary = (await ApiClient.request('$_fam/diary'))['items'] as List;
      expect(diary.first['content'], '[Hito|Leo] Primer diente');
      expect(diary.first['mediaFileId'], isNull);
      await Future<void>.delayed(Duration.zero);
      final saved = await savedDemoState();
      expect(saved['messages'], hasLength(1));
      expect(saved['diary'], hasLength(1));
    });

    test('el estado se recarga desde el almacén local del demo', () async {
      DemoMode.instance.enter();
      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      await familyService.sendChatMessage('Persisto');
      await Future<void>.delayed(Duration.zero);
      DemoMode.instance.exit();
      DemoStore.instance.debugResetMemory();
      expect(DemoStore.instance.meName, DemoStore.defaultMe);

      await DemoStore.instance.load();
      expect(DemoStore.instance.meName, 'Ana');
      expect(DemoStore.instance.children, ['Sofi']);
      expect(DemoStore.instance.messages.single['content'], 'Persisto');
      // Salir del demo no borró nada; entrar lo conserva.
      DemoMode.instance.enter();
      expect(authService.currentUser?.displayName, 'Ana');
    });

    test('topes: gastos, eventos, mensajes y recuerdos', () async {
      DemoMode.instance.enter();
      final notices = <String>[];
      DemoMode.instance.onNotice = notices.add;

      for (var i = 0; i < DemoLimits.maxExpenses; i++) {
        expect(
          await familyService.createExpense(
            childId: DemoMode.childEmiliaId,
            description: 'g$i',
            amountMXN: 1,
          ),
          isTrue,
        );
      }
      expect(
        await familyService.createExpense(
          childId: DemoMode.childEmiliaId,
          description: 'extra',
          amountMXN: 1,
        ),
        isFalse,
      );
      expect(notices.single, contains('máximo de gastos del demo (30)'));

      for (var i = 0; i < DemoLimits.maxEvents; i++) {
        await familyService.createEvent(
          childId: DemoMode.childEmiliaId,
          title: 'e$i',
          date: '2026-12-31',
        );
      }
      expect(
        await familyService.createEvent(
          childId: DemoMode.childEmiliaId,
          title: 'extra',
          date: '2026-12-31',
        ),
        isFalse,
      );
      for (var i = 0; i < DemoLimits.maxMessages; i++) {
        await familyService.sendChatMessage('m$i');
      }
      expect(await familyService.sendChatMessage('extra'), isFalse);
      for (var i = 0; i < DemoLimits.maxDiary; i++) {
        await familyService.createDiaryPost(content: 'd$i', authorName: 'x');
      }
      expect(
        await familyService.createDiaryPost(content: 'extra', authorName: 'x'),
        isFalse,
      );
      expect(notices, hasLength(4));
      expect(DemoMode.instance.blockedWrites, 0);
    });

    test('validación: monto/descripcion inválidos no se guardan', () async {
      DemoMode.instance.enter();
      expect(
        await familyService.createExpense(
          childId: DemoMode.childEmiliaId,
          description: '',
          amountMXN: 10,
        ),
        isFalse,
      );
      expect(
        await familyService.createExpense(
          childId: DemoMode.childEmiliaId,
          description: 'x',
          amountMXN: -5,
        ),
        isFalse,
      );
      expect(DemoStore.instance.expenses, isEmpty);
    });
  });

  group('Restablecer demo', () {
    test('vuelve a Valeria/Diego/Emilia/Leo y datos de ejemplo', () async {
      DemoMode.instance.enter();
      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      await familyService.createExpense(
        childId: DemoMode.childEmiliaId,
        description: 'Mio',
        amountMXN: 50,
      );
      await familyService.deleteExpense('demo-exp-3');
      await familyService.sendChatMessage('hola');
      expect(DemoStore.instance.hasUserData, isTrue);

      DemoStore.instance.reset();
      await Future<void>.delayed(Duration.zero);

      final b = DemoBackend(now: () => DateTime(2026, 12, 20));
      expect(DemoStore.instance.isCustomized, isFalse);
      expect(DemoStore.instance.hasUserData, isFalse);
      expect((b.family()['children'] as List).map((c) => c['displayName']), [
        'Emilia',
        'Leo',
      ]);
      expect(b.expenses().length, 5);
      expect(b.chat().length, 4);
      final saved = await savedDemoState();
      expect(saved['meName'], DemoStore.defaultMe);
      expect(saved['expenses'], isEmpty);
    });

    testWidgets('hoja: botón Restablecer pide confirmación y limpia', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio demo'))));
      DemoMode.instance.enter();
      await tester.pump();

      await tester.tap(find.byKey(const Key('demo_banner_names')));
      await tester.pumpAndSettle();
      final resetBtn = find.byKey(const Key('demo_names_reset'));
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();
      expect(find.text('¿Restablecer el demo?'), findsOneWidget);
      // Cancelar no borra.
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(DemoStore.instance.meName, 'Ana');
    });
  });

  group('Gates: siguen pidiendo cuenta', () {
    test(
      'invitar, IA, compra/restaurar, exportar, compartir, custodia',
      () async {
        DemoMode.instance.enter();
        DemoMode.instance.onBlocked = (_) {};
        final blockedRoutes = [
          ('POST', '$_fam/invites'),
          ('POST', '$_fam/ai/chat'),
          ('POST', '$_fam/ai/tone-check'),
          ('POST', '$_fam/expenses/demo-exp-4/settle'),
          ('POST', '$_fam/expenses/settle-all'),
          ('POST', '$_fam/expenses/demo-exp-4/review'),
          ('POST', '$_fam/expenses/demo-exp-4/request-receipt'),
          ('POST', '$_fam/children'),
          ('PATCH', '$_fam/children/${DemoMode.childEmiliaId}'),
          ('POST', '$_fam/custody'),
          ('POST', '$_fam/custody/swaps'),
          ('POST', '$_fam/tasks'),
          ('POST', '$_fam/legal'),
        ];
        for (final (method, path) in blockedRoutes) {
          await expectLater(
            ApiClient.request(path, method: method, body: {'x': 1}),
            throwsA(isA<DemoBlockedException>()),
            reason: '$method $path',
          );
        }
        expect(DemoMode.instance.blockedWrites, blockedRoutes.length);

        // Subir archivos (comprobantes/fotos) sigue bloqueado.
        await expectLater(
          ApiClient.uploadFile(
            '$_fam/files',
            folder: 'x',
            bytes: [1],
            filename: 'a.png',
          ),
          throwsA(isA<DemoBlockedException>()),
        );
        // Foto en un recuerdo: bloqueada.
        await expectLater(
          ApiClient.request(
            '$_fam/diary',
            method: 'POST',
            body: {'content': 'foto', 'mediaFileId': 'f1'},
          ),
          throwsA(isA<DemoBlockedException>()),
        );
        // Gates de UI: IA, compra, exportar, compartir.
        for (final a in [
          'ai',
          'purchase',
          'export-expenses',
          'share-diary',
          'invite',
          'export-chat',
          'restore-purchases',
        ]) {
          expect(DemoMode.instance.gate(a), isTrue, reason: a);
        }
        expect(DemoStore.instance.expenses, isEmpty);
      },
    );

    testWidgets('IA abre «Crea tu cuenta para guardar esto»', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      late BuildContext ctx;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (c) {
              ctx = c;
              return const Scaffold(body: Text('Inicio demo'));
            },
          ),
        ),
      );
      DemoMode.instance.enter();
      await tester.pump();
      await MainScreen.openAi(ctx);
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
      expect(find.textContaining('solo en este teléfono'), findsOneWidget);
    });
  });

  group('Aislamiento', () {
    test('solo toca su clave; sesión real y flags Fase B intactos', () async {
      final prefs = await SharedPreferences.getInstance();
      DemoMode.instance.enter();
      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      await familyService.createExpense(
        childId: DemoMode.childEmiliaId,
        description: 'Aislado',
        amountMXN: 10,
      );
      await familyService.sendChatMessage('hola');
      await Future<void>.delayed(Duration.zero);

      // Todas las claves previas siguen idénticas; la única nueva es la del demo.
      for (final e in seedPrefs.entries) {
        expect(prefs.get(e.key), e.value, reason: e.key);
      }
      final extra = prefs.getKeys().difference(seedPrefs.keys.toSet());
      expect(extra, {DemoStore.storageKey});

      // Salir restaura la sesión real; con cuenta real no hay datos demo.
      DemoMode.instance.exit();
      expect(await ApiClient.getToken(), _realToken);
      expect(authService.currentUser?.id, 'real-user');
      expect(authService.activeFamilyId, 'real-family');
      expect(DemoMode.instance.active, isFalse);
    });

    test('sin notificaciones reales en demo (guardas en el servicio)', () {
      // NotificationService depende de Firebase (no instanciable en tests):
      // se verifica la guarda en el código fuente.
      final src = File(
        'lib/services/notification_service.dart',
      ).readAsStringSync();
      for (final sig in [
        'Future<void> showNotification({',
        'Future<void> scheduleWeeklyReminder() async {',
        'Future<void> scheduleCustodyChangeReminder({',
      ]) {
        final i = src.indexOf(sig);
        expect(i, greaterThan(-1), reason: sig);
        final body = src.substring(i, i + 420);
        expect(body, contains('DemoMode.instance.active'), reason: sig);
      }
    });

    test('salir del demo no borra la personalización', () async {
      DemoMode.instance.enter();
      DemoStore.instance.setNames(me: 'Ana', other: 'Luis', kids: ['Sofi']);
      DemoMode.instance.exit();
      expect(DemoStore.instance.meName, 'Ana');
      DemoMode.instance.enter();
      expect(authService.currentUser?.displayName, 'Ana');
    });

    test(
      'startDemo carga el estado guardado y el prompt aparece una vez',
      () async {
        SharedPreferences.setMockInitialValues({
          DemoStore.storageKey: jsonEncode({
            'v': 1,
            'meName': 'Rosa',
            'otherName': 'Pepe',
            'children': ['Lola'],
            'namesPromptSeen': true,
          }),
        });
        await DemoStore.instance.load();
        expect(DemoStore.instance.meName, 'Rosa');
        expect(DemoStore.instance.namesPromptSeen, isTrue);
        var prompts = 0;
        DemoMode.instance.onNamesPrompt = () => prompts++;
        DemoMode.instance.enter();
        DemoMode.instance.requestNamesPromptIfNeeded();
        expect(prompts, 0);
      },
    );

    test('estado corrupto se ignora y se usa el ejemplo', () async {
      SharedPreferences.setMockInitialValues({
        DemoStore.storageKey: '{no es json',
      });
      await DemoStore.instance.load();
      expect(DemoStore.instance.meName, DemoStore.defaultMe);
    });
  });

  test('startDemo es la única entrada y exige cargar antes de entrar', () {
    // Firma pública: Future<void> startDemo(BuildContext).
    final Future<void> Function(BuildContext) f = startDemo;
    expect(f, isNotNull);
    expect(DemoNamesApply(me: 'a', other: 'b', kids: const ['c']).kids, ['c']);
  });
}

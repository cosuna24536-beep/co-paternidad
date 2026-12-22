import 'dart:io';

import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/screens/p2p_chat_screen.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('chat: filtros, buscador, sin resultados y quitar filtros', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);

    DemoMode.instance.enter();
    await tester.pumpWidget(_app(const P2pChatScreen()));
    await _settle(tester);

    expect(find.byKey(const Key('message-filter-bar')), findsOneWidget);
    expect(find.byKey(const Key('chat-no-results')), findsNothing);

    await tester.enterText(find.byKey(const Key('message-search')), 'zzzqqq');
    await tester.pump();
    expect(find.byKey(const Key('chat-no-results')), findsOneWidget);
    expect(find.text('Sin resultados'), findsOneWidget);

    await tester.tap(find.text('Quitar filtros'));
    await tester.pump();
    expect(find.byKey(const Key('chat-no-results')), findsNothing);
  });

  testWidgets('chat: cada mensaje muestra fecha y hora completas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);

    DemoMode.instance.enter();
    await tester.pumpWidget(_app(const P2pChatScreen()));
    await _settle(tester);

    final stamp = RegExp(r'^\d{1,2} [a-z]{3} \d{4}, \d{2}:\d{2}$');
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.data != null && stamp.hasMatch(w.data!),
      ),
      findsWidgets,
    );
  });

  test('inicio: checklist despues del saldo y una sola accion prioritaria', () {
    final s = File('lib/screens/dashboard_screen.dart').readAsStringSync();
    final attention = s.indexOf('HomeAttentionSection(');
    final balance = s.indexOf('HomeBalanceCard(');
    final steps = s.indexOf('_buildFirstSteps(context),');
    expect(attention, greaterThan(0));
    expect(balance, greaterThan(attention));
    expect(steps, greaterThan(balance));
    expect(s.substring(attention, balance), contains('initialLimit: 1'));
  });

  test('chat: sin borrar ni archivar mensajes', () {
    final s = File('lib/screens/p2p_chat_screen.dart').readAsStringSync();
    expect(s.toLowerCase(), isNot(contains('archivar')));
    expect(s, isNot(contains('deleteChatMessage')));
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/screens/expenses_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/p2p_chat_screen.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';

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

  group('1. Banner legible completo', () {
    for (final scale in [1.0, 1.3]) {
      testWidgets('ancho 360, texto x$scale: sin truncar ni desbordar', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: _app(const Scaffold(body: Text('Inicio demo'))),
          ),
        );
        DemoMode.instance.enter();
        await tester.pump();

        expect(find.text('Modo demo · datos de ejemplo'), findsOneWidget);
        expect(find.byKey(const Key('demo_banner_names')), findsOneWidget);
        expect(find.text('Salir del demo'), findsOneWidget);
        final para = tester.renderObject<RenderParagraph>(
          find.byKey(const Key('demo_banner_text')),
        );
        expect(para.didExceedMaxLines, isFalse, reason: 'texto truncado');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('3/4. Gastos demo: saldar honesto y balance neto', () {
    testWidgets('saldar pide cuenta y una sola direccion neta', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoMode.instance.enter();
      await tester.pumpWidget(
        _app(const MainScreen(screensOverride: [ExpensesScreen()])),
      );
      await _settle(tester);

      // Una sola direccion: no aparece la otra tarjeta con $0.00.
      expect(find.textContaining('Le debes a'), findsWidgets);
      expect(find.text('Diego te debe'), findsNothing);
      expect(find.text(r'$0.00'), findsNothing);

      // Boton honesto: nada de SPEI / CoDi ni monto prometido.
      expect(find.textContaining('SPEI'), findsNothing);
      expect(find.textContaining('CoDi'), findsNothing);
      final saldar = find.text('Saldar (requiere cuenta)');
      expect(saldar, findsOneWidget);

      await tester.ensureVisible(saldar);
      await tester.pumpAndSettle();
      await tester.tap(saldar);
      await tester.pumpAndSettle();
      expect(find.text('Crea tu cuenta para guardar esto'), findsOneWidget);
    });
  });

  group('5. Un solo aviso de gasto y burbuja sin doble palomita', () {
    String src(String f) => File('lib/screens/$f').readAsStringSync();

    test('gasto: el snackbar generico solo se encola fuera de demo', () {
      final s = src('expenses_screen.dart');
      final i = s.indexOf("'Gasto registrado. Ya aparece en el balance.'");
      expect(i, greaterThan(0));
      final before = s.substring(i - 700, i);
      expect(before, contains('if (!DemoMode.instance.active)'));
      // Textos reales intactos.
      expect(s, contains("'Compra sugerida. Le avisamos al otro padre o madre.'"));
      expect(s, contains("'Gasto privado registrado. Solo tú lo ves.'"));
    });

    testWidgets('chat demo: mis burbujas llevan una palomita, no dos', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      DemoMode.instance.enter();
      await tester.pumpWidget(_app(const P2pChatScreen()));
      await _settle(tester);

      expect(find.byIcon(PhosphorIconsRegular.checks), findsNothing);
      expect(find.byIcon(PhosphorIconsRegular.check), findsWidgets);
    });

    test('fuera de demo la palomita doble real sigue en el codigo', () {
      final c = src('p2p_chat_screen.dart');
      expect(c, contains('PhosphorIconsRegular.checks'));
      expect(c, contains('DemoMode.instance.active'));
    });
  });

  group('2. Toasts demo sin promesa de envio', () {
    // Los toasts viven en callbacks privados de pantallas pesadas; se
    // verifica que cada rama demo exista y que el texto real siga intacto.
    String src(String f) => File('lib/screens/$f').readAsStringSync();

    test('gasto: demo propio; real intacto', () {
      final s = src('expenses_screen.dart');
      expect(s, contains("'Gasto guardado en el demo.'"));
      expect(s, contains("'Gasto cancelado en el demo.'"));
      expect(s, contains("'Gasto pendiente de envío. Se envía en 5 segundos.'"));
      expect(s, contains("'Envío cancelado. Quedó como borrador.'"));
    });

    test('mensaje y evento: demo propio; real intacto', () {
      final c = src('p2p_chat_screen.dart');
      expect(c, contains('Mensaje guardado en el demo. No se envía a nadie.'));
      expect(c, contains("'Mensaje enviado. Gracias por cuidar el tono.'"));
      final k = src('calendar_screen.dart');
      expect(k, contains("'Evento guardado en el demo.'"));
      expect(k, contains("'Evento agregado al calendario.'"));
      expect(k, contains("'Evento cancelado en el demo.'"));
    });

    test('ninguna cadena demo promete envio ni sincronizacion', () {
      for (final f in [
        'expenses_screen.dart',
        'p2p_chat_screen.dart',
        'calendar_screen.dart',
      ]) {
        final demoStrings = RegExp(r"'([^']*en el demo[^']*)'")
            .allMatches(src(f))
            .map((m) => m.group(1)!);
        for (final t in demoStrings) {
          expect(t.toLowerCase(), isNot(contains('se envía en')));
          expect(t.toLowerCase(), isNot(contains('sincroniz')));
        }
      }
    });
  });
}

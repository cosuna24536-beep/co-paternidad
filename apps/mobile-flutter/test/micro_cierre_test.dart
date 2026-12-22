import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/models/biff_analyzer.dart';
import 'package:coparenting_flutter/screens/expenses_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/biff_composer.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';
import 'package:coparenting_flutter/widgets/micro_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tense =
    'Siempre llegas tarde y es tu culpa. Tienes que recoger a Sofía a las 5.';

Widget _wrap(Widget child, {bool reduced = false}) => MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: c!,
      ),
      home: Scaffold(body: Align(alignment: Alignment.topCenter, child: child)),
    );

double _fillWidth(WidgetTester t, Finder bar) => t
    .getSize(find.descendant(
        of: bar, matching: find.byType(FractionallySizedBox)))
    .width;

final _navKey = GlobalKey<NavigatorState>();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  group('1. barra de progreso con resorte', () {
    testWidgets('se rellena segun el valor (alto > 0) y sube al avanzar',
        (t) async {
      Widget bar(double v) => _wrap(SizedBox(
            width: 200,
            child: SpringProgressBar(
              key: const ValueKey('bar'),
              value: v,
              color: Colors.blue,
              trackColor: Colors.grey,
              height: 6,
            ),
          ));
      final k = find.byKey(const ValueKey('bar'));
      await t.pumpWidget(bar(0.4));
      await t.pumpAndSettle();
      expect(t.getSize(find.descendant(
              of: k, matching: find.byType(FractionallySizedBox))).height,
          6);
      expect(_fillWidth(t, k), closeTo(80, 0.5));
      await t.pumpWidget(bar(0.8));
      await t.pump(const Duration(milliseconds: 100));
      final mid = _fillWidth(t, k);
      expect(mid, greaterThan(80));
      await t.pumpAndSettle();
      expect(_fillWidth(t, k), closeTo(160, 0.5));
    });

    testWidgets('reducir movimiento: salta al valor', (t) async {
      Widget bar(double v) => _wrap(
            SizedBox(
              width: 200,
              child: SpringProgressBar(
                key: const ValueKey('bar'),
                value: v,
                color: Colors.blue,
                trackColor: Colors.grey,
                height: 6,
              ),
            ),
            reduced: true,
          );
      await t.pumpWidget(bar(0.2));
      await t.pumpWidget(bar(0.6));
      await t.pump();
      expect(_fillWidth(t, find.byKey(const ValueKey('bar'))),
          closeTo(120, 0.5));
    });

    testWidgets('checklist 2/5 y 3/5: la barra se rellena', (t) async {
      List<FirstStep> steps(int done) => [
            for (var i = 0; i < 5; i++)
              FirstStep(label: 'Paso $i', done: i < done, onTap: () {}),
          ];
      final k = find.byKey(const ValueKey('first_steps_bar'));
      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(2))));
      await t.pump(const Duration(seconds: 2));
      final w2 = _fillWidth(t, k);
      final total = t.getSize(k).width;
      expect(w2, greaterThan(0));
      expect(w2 / total, closeTo(0.4, 0.01));
      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(3))));
      await t.pump(const Duration(seconds: 2));
      expect(_fillWidth(t, k) / total, closeTo(0.6, 0.01));
    });
  });

  group('2. gastos demo: total al guardar sin reentrar', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(
          {'cpmx_onboarding_tour_seen': true});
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
      DemoStore.instance.debugResetMemory();
      authService.debugSetSession(null, null);
    });

    testWidgets('guardar actualiza aporte total y balance de inmediato; Deshacer revierte',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(412, 1400);
      addTearDown(t.view.reset);
      DemoMode.instance.enter();
      await t.pumpWidget(MaterialApp(
        navigatorKey: _navKey,
        theme: AppTheme.lightTheme,
        builder: (c, child) => DemoShell(navigatorKey: _navKey, child: child),
        home: const MainScreen(screensOverride: [ExpensesScreen()]),
      ));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.textContaining(r'aporte total $6,670'), findsOneWidget);

      ExpensesScreen.openAddExpense!();
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).at(0), 'Prueba');
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '200');
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar gasto'));
      // Mucho antes de los 5 s de antes: ya debe estar reflejado.
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(find.textContaining(r'aporte total $6,870'), findsOneWidget);
      expect(find.textContaining(r'aporte total $6,670'), findsNothing);

      await t.tap(find.text('Deshacer'));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(find.textContaining(r'aporte total $6,670'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 6));
    });
  });

  group('3. BIFF demo: suavizar de verdad', () {
    String suggest(String text, {required bool demo, BiffStyle? style}) {
      final a = analyzeMessage(text);
      final fixes = demo ? withSoftReplacements(a.findings) : a.findings;
      return rewriteInStyle(
          applyFindings(a.text, fixes), style ?? BiffStyle.cortesCooperativo);
    }

    test('demo: reglas locales deterministas dejan un tono calmo', () {
      for (final style in BiffStyle.values) {
        final out = suggest(_tense, demo: true, style: style);
        expect(out, isNot(_tense));
        expect(out.toLowerCase(), isNot(contains('culpa')));
        expect(out.toLowerCase(), isNot(contains('tienes que')));
        expect(out.toLowerCase(), isNot(contains('siempre')));
        final tone = analyzeMessage(out).tone;
        expect(tone == ToneLabel.neutral || tone == ToneLabel.colaborativo,
            isTrue,
            reason: '$style -> $tone: $out');
        expect(suggest(_tense, demo: true, style: style), out);
      }
    });

    test('fuera de demo la sugerencia real no cambia', () {
      final out = suggest(_tense, demo: false, style: BiffStyle.firmeBreve);
      expect(out.toLowerCase(), contains('tienes que'));
      expect(out.toLowerCase(), contains('culpa'));
    });

    testWidgets('demo: aplicar mejora el tono y muestra la palomita 1.8 s',
        (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      DemoMode.instance.enter();
      addTearDown(DemoMode.instance.exit);
      final c = TextEditingController(text: _tense);
      await t.pumpWidget(_wrap(
        BiffComposer(controller: c, isSending: false, onSend: () async {}),
      ));
      await t.pump();
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsNothing);
      await t.tap(find.byTooltip('Revisar mensaje'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Aplicar al borrador'));
      await t.pumpAndSettle();
      await t.tap(find.text('Aplicar al borrador'));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(c.text, isNot(_tense));
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsOneWidget);
      await t.pump(const Duration(milliseconds: 2000));
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsNothing);
    });
  });
}

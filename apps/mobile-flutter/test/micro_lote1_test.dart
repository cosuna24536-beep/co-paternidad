import 'package:coparenting_flutter/models/biff_analyzer.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/biff_composer.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';
import 'package:coparenting_flutter/widgets/invite_code_field.dart';
import 'package:coparenting_flutter/widgets/micro_motion.dart';
import 'package:coparenting_flutter/widgets/tone_needle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _wrap(Widget child, {bool reduced = false}) => MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: c!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('1. codigo de invitacion por casillas', () {
    testWidgets('escribe, avanza y pega codigo completo desde un enlace',
        (t) async {
      final c = TextEditingController();
      String? done;
      await t.pumpWidget(_wrap(
        InviteCodeField(controller: c, onCompleted: (v) => done = v),
      ));
      final input = find.byKey(const ValueKey('invite_code_input'));
      await t.enterText(input, 'abcd');
      await t.pump();
      expect(c.text, 'ABCD');
      for (final ch in ['A', 'B', 'C', 'D']) {
        expect(find.text(ch), findsOneWidget);
      }
      expect(done, isNull);

      await t.enterText(input, 'https://x.com/join?code=zx9k2m4p');
      await t.pump();
      expect(c.text, 'ZX9K2M4P');
      expect(done, 'ZX9K2M4P');
    });

    testWidgets('recorta a 8 y descarta simbolos; expone semantics', (t) async {
      final c = TextEditingController();
      await t.pumpWidget(_wrap(InviteCodeField(controller: c)));
      await t.enterText(
        find.byKey(const ValueKey('invite_code_input')),
        'ab-12 cd34xyz',
      );
      await t.pump();
      expect(c.text.length, 8);
      expect(c.text, 'AB12CD34');
      expect(
        find.bySemanticsLabel('Código de invitación'),
        findsOneWidget,
      );
    });

    testWidgets('error sacude las casillas; con reducir movimiento no se mueven',
        (t) async {
      Future<double> shakeDx(bool reduced) async {
        final c = TextEditingController(text: 'ABC');
        Widget field(int trigger) => _wrap(
              InviteCodeField(
                controller: c,
                hasError: trigger > 0,
                errorTrigger: trigger,
              ),
              reduced: reduced,
            );
        await t.pumpWidget(field(0));
        final before = t.getTopLeft(find.byType(Shake));
        final firstBox = find.byType(AnimatedContainer).first;
        final x0 = t.getTopLeft(firstBox).dx;
        await t.pumpWidget(field(1));
        await t.pump(const Duration(milliseconds: 45));
        final x1 = t.getTopLeft(firstBox).dx;
        expect(t.getTopLeft(find.byType(Shake)), before);
        await t.pumpAndSettle();
        return x1 - x0;
      }

      expect((await shakeDx(false)).abs(), greaterThan(0.5));
      expect((await shakeDx(true)).abs(), lessThan(0.01));
    });

    testWidgets('exito dibuja la palomita en las casillas', (t) async {
      final c = TextEditingController(text: 'ABCD1234');
      await t.pumpWidget(_wrap(InviteCodeField(controller: c, success: true)));
      expect(find.byType(DrawnCheck), findsNWidgets(8));
      await t.pumpAndSettle();
    });
  });

  group('2. checklist primeros pasos', () {
    List<FirstStep> steps(int done) => [
          for (var i = 0; i < 3; i++)
            FirstStep(label: 'Paso $i', done: i < done, onTap: () {}),
        ];

    testWidgets('ticker, palomita dibujada y barra con resorte', (t) async {
      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(1))));
      await t.pump(const Duration(milliseconds: 800));
      expect(find.text('1/3'), findsOneWidget);
      expect(find.byKey(const ValueKey('first_steps_bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('step_check')), findsOneWidget);

      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(2))));
      await t.pump(const Duration(milliseconds: 100));
      // En transicion conviven el valor viejo y el nuevo (ticker).
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.byKey(const ValueKey('step_check')), findsNWidgets(2));
      await t.pump(const Duration(milliseconds: 800));
      await t.pump();
      expect(find.text('1/3'), findsNothing);
      expect(find.text('2/3'), findsOneWidget);
    });

    testWidgets('reducir movimiento: sin conteo intermedio ni trazo animado',
        (t) async {
      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(1)), reduced: true));
      await t.pumpWidget(_wrap(FirstStepsCard(steps: steps(2)), reduced: true));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('1/3'), findsNothing);
      expect(find.text('2/3'), findsOneWidget);
      final checks = t.widgetList<DrawnCheck>(find.byType(DrawnCheck));
      expect(checks.length, 2);
    });
  });

  group('3. paywall: ticker sin cambiar precios', () {
    Widget app({bool reduced = false}) => MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: c!,
          ),
          home: const PaywallScreen(),
        );

    testWidgets('al cambiar a Anual el precio sube con ticker y CTA con fundido',
        (t) async {
      await t.binding.setSurfaceSize(const Size(412, 2400));
      await t.pumpWidget(app());
      expect(find.text('\$119 MXN'), findsOneWidget);
      await t.tap(find.textContaining('Anual'));
      await t.pump(const Duration(milliseconds: 100));
      // Mitad de transicion: conviven precio anterior y nuevo.
      expect(find.text('\$119 MXN'), findsOneWidget);
      expect(find.text('\$899 MXN'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('\$119 MXN'), findsNothing);
      expect(find.text('\$899 MXN'), findsOneWidget);
      expect(find.text('\$599 MXN'), findsOneWidget);
      await t.tap(find.text('Esencial'));
      await t.pumpAndSettle();
      expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
      expect(find.textContaining('Primer cobro: \$599 MXN al año'),
          findsOneWidget);
    });

    testWidgets('reducir movimiento: cambio con fundido minimo, mismos precios',
        (t) async {
      await t.binding.setSurfaceSize(const Size(412, 2400));
      await t.pumpWidget(app(reduced: true));
      await t.tap(find.textContaining('Anual'));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump();
      expect(find.text('\$119 MXN'), findsNothing);
      expect(find.text('\$899 MXN'), findsOneWidget);
      expect(find.text('\$599 MXN'), findsOneWidget);
    });

    testWidgets('seleccionar plan hace pop sin alterar la seleccion', (t) async {
      await t.binding.setSurfaceSize(const Size(412, 2400));
      await t.pumpWidget(app());
      expect(find.byType(SelectionPop), findsNWidgets(2));
      await t.tap(find.text('Esencial'));
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();
      expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
    });
  });

  group('4. gastos: balance animado, entrada deslizada', () {
    testWidgets('AnimatedCounter cuenta del anterior al nuevo valor', (t) async {
      String fmt(double v) => v.toStringAsFixed(0);
      Widget w(double v) => _wrap(AnimatedCounter(value: v, format: fmt));
      await t.pumpWidget(w(100));
      expect(find.text('100'), findsOneWidget);
      await t.pumpWidget(w(300));
      await t.pump(const Duration(milliseconds: 200));
      final mid = int.parse(
        (t.widget(find.byType(Text)) as Text).data!,
      );
      expect(mid, greaterThan(100));
      expect(mid, lessThan(300));
      await t.pumpAndSettle();
      expect(find.text('300'), findsOneWidget);
    });

    testWidgets('AnimatedCounter con reducir movimiento salta al valor',
        (t) async {
      String fmt(double v) => v.toStringAsFixed(0);
      Widget w(double v) =>
          _wrap(AnimatedCounter(value: v, format: fmt), reduced: true);
      await t.pumpWidget(w(100));
      await t.pumpWidget(w(300));
      await t.pump();
      expect(find.text('300'), findsOneWidget);
    });

    testWidgets('AnimatedCounter arranca desde "from" (tras recargar)',
        (t) async {
      String fmt(double v) => v.toStringAsFixed(0);
      await t.pumpWidget(
        _wrap(AnimatedCounter(value: 500, from: 200, format: fmt)),
      );
      await t.pump(const Duration(milliseconds: 150));
      final mid = int.parse((t.widget(find.byType(Text)) as Text).data!);
      expect(mid, inInclusiveRange(200, 499));
      await t.pumpAndSettle();
      expect(find.text('500'), findsOneWidget);
    });

    testWidgets('SlideInEntry desliza; con reducir movimiento aparece directo',
        (t) async {
      const key = ValueKey('slide');
      await t.pumpWidget(
        _wrap(const SlideInEntry(child: SizedBox(key: key, width: 40, height: 40))),
      );
      final x0 = t.getTopLeft(find.byKey(key)).dx;
      await t.pump(const Duration(milliseconds: 60));
      final x1 = t.getTopLeft(find.byKey(key)).dx;
      await t.pumpAndSettle();
      final xEnd = t.getTopLeft(find.byKey(key)).dx;
      expect(x0, greaterThan(xEnd));
      expect(x1, greaterThan(xEnd));

      await t.pumpWidget(_wrap(
        const SlideInEntry(child: SizedBox(key: key, width: 40, height: 40)),
        reduced: true,
      ));
      expect(t.getTopLeft(find.byKey(key)).dx, closeTo(xEnd, 0.01));
    });
  });

  group('5. mensajes/BIFF', () {
    testWidgets('ScaleInEntry entra con escala y reducir movimiento no escala',
        (t) async {
      const key = ValueKey('bubble');
      await t.pumpWidget(_wrap(
        const ScaleInEntry(child: SizedBox(key: key, width: 100, height: 40)),
      ));
      final w0 = t.getSize(find.byKey(key)).width;
      expect(w0, 100); // el layout no cambia, solo el transform
      final r = t.getRect(find.byKey(key));
      await t.pump(const Duration(milliseconds: 30));
      expect(t.getRect(find.byKey(key)).width, lessThan(100));
      await t.pumpAndSettle();
      expect(r.width, lessThan(100));
      expect(t.getRect(find.byKey(key)).width, closeTo(100, 0.5));
    });

    test('posicion de la aguja: calmado a la derecha, hostil a la izquierda', () {
      final hostile =
          toneNeedlePosition(ToneLabel.confrontativo, ToneIntensity.alto);
      final tense = toneNeedlePosition(ToneLabel.tenso, ToneIntensity.medio);
      final neutral = toneNeedlePosition(ToneLabel.neutral, ToneIntensity.medio);
      final coop =
          toneNeedlePosition(ToneLabel.colaborativo, ToneIntensity.medio);
      expect(hostile, lessThan(tense));
      expect(tense, lessThan(neutral));
      expect(neutral, lessThan(coop));
      expect(hostile, greaterThanOrEqualTo(0));
      expect(coop, lessThanOrEqualTo(1));
    });

    testWidgets('la aguja se desliza suave en vez de saltar', (t) async {
      Widget w(double p) => _wrap(ToneNeedle(position: p));
      await t.pumpWidget(w(0.1));
      final marker = find.byKey(const ValueKey('tone_needle_marker'));
      final x0 = t.getTopLeft(marker).dx;
      await t.pumpWidget(w(0.9));
      await t.pump(const Duration(milliseconds: 100));
      final xMid = t.getTopLeft(marker).dx;
      await t.pumpAndSettle();
      final x1 = t.getTopLeft(marker).dx;
      expect(xMid, greaterThan(x0));
      expect(xMid, lessThan(x1));
    });

    testWidgets('reducir movimiento: la aguja salta sin intermedios', (t) async {
      Widget w(double p) => _wrap(ToneNeedle(position: p), reduced: true);
      await t.pumpWidget(w(0.1));
      final marker = find.byKey(const ValueKey('tone_needle_marker'));
      await t.pumpWidget(w(0.9));
      await t.pump();
      final x1 = t.getTopLeft(marker).dx;
      await t.pumpAndSettle();
      expect(t.getTopLeft(marker).dx, closeTo(x1, 0.01));
    });

    testWidgets('palomita breve al pasar de hostil a neutral', (t) async {
      final c = TextEditingController(
        text:
            'Eres un irresponsable, como siempre llegas tarde. Recoge a Sofía a las 5 pm.',
      );
      await t.pumpWidget(_wrap(
        BiffComposer(controller: c, isSending: false, onSend: () async {}),
      ));
      await t.pump();
      expect(find.byType(ToneNeedle), findsOneWidget);
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsNothing);
      c.text = 'Hola, ¿podrías recoger a Sofía a las 5? Gracias.';
      await t.pump();
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsOneWidget);
      await t.pump(const Duration(milliseconds: 2000));
      expect(find.byKey(const ValueKey('tone_neutralized_check')),
          findsNothing);
    });
  });
}

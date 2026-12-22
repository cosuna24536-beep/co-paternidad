import 'package:coparenting_flutter/screens/onboarding_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_motion.dart';
import 'package:coparenting_flutter/widgets/custody_month_grid.dart';
import 'package:coparenting_flutter/widgets/micro_motion.dart';
import 'package:coparenting_flutter/widgets/onboarding_mini_widgets.dart';
import 'package:coparenting_flutter/widgets/quick_actions_sheet.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, {bool reduced = false}) => MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: c!,
      ),
      home: home,
    );

Color? _dayColor(WidgetTester t, int i) {
  final box = t.widget<Container>(
    find
        .descendant(
          of: find.byKey(ValueKey('mini_day_$i')),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('6. onboarding con minimundos vivos', () {
    Future<void> boot(WidgetTester t, {bool reduced = false}) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(412, 915);
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const OnboardingScreen(), reduced: reduced));
    }

    testWidgets('custodia se marca sola, dia por dia, y queda quieta', (t) async {
      await boot(t);
      await t.pump();
      final empty = _dayColor(t, 6);
      await t.pump(const Duration(milliseconds: 1200));
      // A mitad de la pasada ya hay dias marcados y el ultimo aun no.
      expect(_dayColor(t, 0), isNot(empty));
      expect(_dayColor(t, 6), empty);
      await t.pumpAndSettle();
      expect(_dayColor(t, 6), isNot(empty));
      expect(find.byType(MiniCustodyWidget), findsOneWidget);
    });

    testWidgets('slide 2: gasto 50/50 con barra y cifras que suben a 600',
        (t) async {
      await boot(t);
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 1500));
      expect(find.byType(MiniExpenseSplitWidget), findsOneWidget);
      expect(find.byKey(const ValueKey('mini_split_a')), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('Tú \$600'), findsOneWidget);
      expect(find.text('Otro \$600'), findsOneWidget);
      expect(find.text('50 / 50'), findsOneWidget);
      // Pastillas existentes siguen ahi.
      expect(find.text('Custodia y agenda'), findsOneWidget);
      expect(find.text('Gastos 50/50'), findsOneWidget);
    });

    testWidgets('slide 3: el mensaje se suaviza; Saltar, dots y CTA intactos',
        (t) async {
      await boot(t);
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(MiniToneSoftenWidget.harsh), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('mini_soft_bubble')), findsOneWidget);
      expect(find.text('Tono: cordial'), findsOneWidget);
      expect(find.text('Comienza gratis'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-demo-entry')), findsOneWidget);
    });

    testWidgets('reducir movimiento: estado final inmediato, sin animacion',
        (t) async {
      await boot(t, reduced: true);
      await t.pump();
      final first = _dayColor(t, 0);
      final last = _dayColor(t, 6);
      expect(first, isNotNull);
      expect(last, isNotNull);
      // Ya estan marcados desde el primer cuadro (distinto del color vacio).
      final palette = AppTheme.of(t.element(find.byType(MiniCustodyWidget)));
      expect(first, palette.primary);
      expect(last, palette.coral);
      await t.tap(find.text('Siguiente'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 20));
      expect(find.text('Tú \$600'), findsOneWidget);
    });
  });

  group('7. hoja rapida desde el boton +', () {
    Future<void> open(WidgetTester t, {bool reduced = false}) async {
      await t.pumpWidget(_app(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showQuickActionsSheet(context),
              child: const Text('abrir'),
            ),
          ),
        ),
        reduced: reduced,
      ));
      await t.tap(find.text('abrir'));
    }

    testWidgets('nace con escala y las opciones entran escalonadas 60 ms',
        (t) async {
      await open(t);
      await t.pump();
      await t.pump(const Duration(milliseconds: 130));
      // A 130 ms la primera opcion ya es visible y la ultima aun casi no.
      double opacityOf(String label) {
        final fade = find.ancestor(
          of: find.text(label),
          matching: find.byType(FadeTransition),
        );
        return t.widget<FadeTransition>(fade.first).opacity.value;
      }

      final o1 = opacityOf('Registrar gasto');
      final o3 = opacityOf('Nuevo mensaje');
      expect(o1, greaterThan(o3));
      expect(o3, lessThan(0.5));
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('quick_sheet_drag')),
          matching: find.byType(ScaleTransition),
        ),
        findsWidgets,
      );
      await t.pumpAndSettle();
      expect(opacityOf('Nuevo mensaje'), 1.0);
    });

    testWidgets('arrastre hacia abajo sigue el dedo; corto vuelve, largo cierra',
        (t) async {
      await open(t);
      await t.pumpAndSettle();
      final handle = find.byKey(const ValueKey('quick_sheet_drag'));
      final y0 = t.getTopLeft(handle).dy;
      final g = await t.startGesture(t.getCenter(find.text('Nuevo evento')));
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, 40));
      await t.pump();
      expect(t.getTopLeft(handle).dy, greaterThan(y0 + 30));
      await g.up();
      await t.pumpAndSettle();
      // Soltar corto: vuelve a su sitio y sigue abierta.
      expect(find.text('Nuevo evento'), findsOneWidget);
      expect(t.getTopLeft(handle).dy, closeTo(y0, 1));

      await t.fling(find.text('Nuevo evento'), const Offset(0, 300), 1200);
      await t.pumpAndSettle();
      expect(find.text('Nuevo evento'), findsNothing);
    });

    testWidgets('reducir movimiento: fundido simple, sin escala ni escalonado',
        (t) async {
      await open(t, reduced: true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      expect(find.text('Nuevo mensaje'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('quick_sheet_drag')),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      await t.pumpAndSettle();
    });

    testWidgets('las 3 opciones devuelven su accion', (t) async {
      MainQuickAction? got;
      await t.pumpWidget(_app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => got = await showQuickActionsSheet(context),
            child: const Text('abrir'),
          ),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      await t.tap(find.text('Nuevo mensaje'));
      await t.pumpAndSettle();
      expect(got, MainQuickAction.message);
    });
  });

  group('8. calendario', () {
    CustodyMonthGrid grid(DateTime month, DateTime sel) => CustodyMonthGrid(
          month: month,
          today: DateTime(2026, 12, 20),
          selected: sel,
          ownerOf: (_) => DayOwner.me,
          isHoliday: (_) => false,
          eventCount: (_) => 0,
          hasCancelled: (_) => false,
          onSelect: (_) {},
          otherLabel: 'Otro',
        );

    testWidgets('mes siguiente entra por la derecha, anterior por la izquierda',
        (t) async {
      Widget host(DateTime m, {bool reduced = false}) => _app(
            Scaffold(
              body: MonthSlideSwitcher(
                month: m,
                child: SizedBox(
                  key: ValueKey('m${m.month}'),
                  width: 200,
                  height: 50,
                ),
              ),
            ),
            reduced: reduced,
          );
      await t.pumpWidget(host(DateTime(2026, 12)));
      await t.pumpWidget(host(DateTime(2027, 1)));
      await t.pump(const Duration(milliseconds: 60));
      final xFinalProbe = t.getTopLeft(find.byKey(const ValueKey('m1'))).dx;
      await t.pumpAndSettle();
      final xEnd = t.getTopLeft(find.byKey(const ValueKey('m1'))).dx;
      expect(xFinalProbe, greaterThan(xEnd)); // venia desde la derecha
      expect(find.byKey(const ValueKey('m12')), findsNothing);

      await t.pumpWidget(host(DateTime(2026, 12)));
      await t.pump(const Duration(milliseconds: 60));
      final xBack = t.getTopLeft(find.byKey(const ValueKey('m12'))).dx;
      await t.pumpAndSettle();
      expect(xBack, lessThan(t.getTopLeft(find.byKey(const ValueKey('m12'))).dx));

      // Reducir movimiento: sin desplazamiento.
      await t.pumpWidget(host(DateTime(2027, 1), reduced: true));
      await t.pump(const Duration(milliseconds: 30));
      final xr = t.getTopLeft(find.byKey(const ValueKey('m1'))).dx;
      await t.pumpAndSettle();
      expect(xr, closeTo(t.getTopLeft(find.byKey(const ValueKey('m1'))).dx, 0.01));
    });

    testWidgets('dia seleccionado hace pop (escala) y la rejilla sigue igual',
        (t) async {
      await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: grid(DateTime(2026, 12), DateTime(2026, 12, 3)),
        ),
      )));
      await t.pumpAndSettle();
      expect(find.byType(SelectionPop), findsWidgets);
      await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: grid(DateTime(2026, 12), DateTime(2026, 12, 4)),
        ),
      )));
      await t.pump(const Duration(milliseconds: 70));
      final pops = t
          .widgetList<Transform>(find.descendant(
            of: find.byType(SelectionPop),
            matching: find.byType(Transform),
          ))
          .where((w) => w.transform.getMaxScaleOnAxis() > 1.001);
      expect(pops, isNotEmpty);
      await t.pumpAndSettle();
    });
  });

  group('9. diario y demo', () {
    testWidgets('StaggeredEntry escalona recuerdos (60 ms por indice)', (t) async {
      await t.pumpWidget(_app(Column(children: const [
        StaggeredEntry(index: 0, child: SizedBox(key: ValueKey('a'), height: 10)),
        StaggeredEntry(index: 3, child: SizedBox(key: ValueKey('b'), height: 10)),
      ])));
      await t.pump(const Duration(milliseconds: 100));
      double op(String k) => t
          .widget<Opacity>(find.ancestor(
            of: find.byKey(ValueKey(k)),
            matching: find.byType(Opacity),
          ).first)
          .opacity;
      expect(op('a'), greaterThan(op('b')));
      await t.pumpAndSettle();
      expect(op('b'), 1.0);
    });
  });
}

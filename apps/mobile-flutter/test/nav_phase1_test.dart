import 'package:coparenting_flutter/main.dart' show AppScrollBehavior;
import 'package:coparenting_flutter/widgets/app_tabs.dart';
import 'package:coparenting_flutter/widgets/floating_dock.dart';
import 'package:coparenting_flutter/widgets/quick_actions_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
  scrollBehavior: const AppScrollBehavior(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: child!,
  ),
  home: home,
);

void main() {
  for (final reduce in [false, true]) {
    testWidgets('barra: 4 destinos, boton centrado e indicador ($reduce)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var centerTaps = 0;
      const labels = ['Inicio', 'Calendario', 'Gastos', 'Mensajes'];
      for (final width in [360.0, 384.0, 600.0]) {
        var selected = 0;
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          _app(
            StatefulBuilder(
              key: ValueKey(width),
              builder: (context, setState) => Scaffold(
                bottomNavigationBar: FloatingDock(
                  selectedIndex: selected,
                  unread: 0,
                  onSelected: (i) => setState(() => selected = i),
                  onCenterTap: () => centerTaps++,
                ),
              ),
            ),
            reduce: reduce,
          ),
        );
        await tester.pumpAndSettle();
        for (final label in labels) {
          expect(find.text(label), findsOneWidget);
        }
        expect(find.text('IA'), findsNothing);

        double x(Finder f) => tester.getCenter(f).dx;
        final center = find.byKey(FloatingDock.centerKey);
        final barX = x(find.byType(FloatingDock));
        expect(x(center), moreOrLessEquals(barX, epsilon: 0.01));
        // Destinos simetricos respecto al boton.
        for (var i = 0; i < 2; i++) {
          expect(
            barX - x(find.text(labels[i])),
            moreOrLessEquals(x(find.text(labels[3 - i])) - barX, epsilon: 0.01),
          );
        }

        final indicator = find.byKey(FloatingDock.indicatorKey);
        expect(
          tester.widget<AnimatedPositioned>(indicator).duration,
          reduce ? Duration.zero : const Duration(milliseconds: 320),
        );
        final box = find.descendant(
          of: indicator,
          matching: find.byType(DecoratedBox),
        );
        final start = x(box);
        await tester.tap(find.text('Mensajes'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final mid = x(box);
        await tester.pumpAndSettle();
        final end = x(box);
        expect(end, moreOrLessEquals(x(find.text('Mensajes')), epsilon: 0.01));
        if (reduce) {
          expect(mid, end);
        } else {
          expect(mid, greaterThan(start));
          expect(mid, lessThan(end));
        }
        await tester.tap(center);
        await tester.pumpAndSettle();
      }
      expect(centerTaps, 3);
    });

    testWidgets('hoja rapida: 3 acciones y cierre al deslizar ($reduce)', (
      tester,
    ) async {
      MainQuickAction? result;
      var closed = false;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showQuickActionsSheet(context);
                closed = true;
              },
              child: const Text('abrir'),
            ),
          ),
          reduce: reduce,
        ),
      );

      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar gasto'), findsOneWidget);
      expect(find.text('Nuevo evento'), findsOneWidget);
      expect(find.text('Nuevo mensaje'), findsOneWidget);

      await tester.fling(
        find.text('Registrar gasto'),
        const Offset(0, 400),
        1500,
      );
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect(result, isNull);

      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuevo evento'));
      await tester.pumpAndSettle();
      expect(result, MainQuickAction.event);
    });

    testWidgets('pestanas superiores cambian de contenido ($reduce)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          AppTabs(
            length: 2,
            child: Scaffold(
              appBar: AppBar(
                bottom: const TabBar(
                  tabs: [Tab(text: 'A'), Tab(text: 'B')],
                ),
              ),
              body: const AppTabView(children: [Text('uno'), Text('dos')]),
            ),
          ),
          reduce: reduce,
        ),
      );
      expect(find.byType(TabBarView), reduce ? findsNothing : findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(find.text('dos'), findsOneWidget);
      expect(find.text('uno'), findsNothing);
    });
  }
}

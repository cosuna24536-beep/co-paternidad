import 'package:coparenting_flutter/widgets/app_tabs.dart';
import 'package:coparenting_flutter/widgets/quick_actions_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: child!,
  ),
  home: home,
);

void main() {
  for (final reduce in [false, true]) {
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

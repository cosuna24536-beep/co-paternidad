import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/widgets/app_motion.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';

Widget _wrap(Widget c, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: c),
  ),
);

void main() {
  testWidgets('FirstStepsCard muestra 2/4 y el siguiente paso', (t) async {
    var tapped = '';
    await t.pumpWidget(
      _wrap(
        FirstStepsCard(
          steps: [
            FirstStep(label: 'A', done: true, onTap: () {}),
            FirstStep(label: 'B', done: true, onTap: () {}),
            FirstStep(label: 'C', done: false, onTap: () => tapped = 'C'),
            FirstStep(label: 'D', done: false, onTap: () => tapped = 'D'),
          ],
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
    expect(find.text('2/4'), findsOneWidget);
    expect(find.text('2 de 4 listos'), findsOneWidget);
    await t.tap(find.widgetWithText(ElevatedButton, 'C'));
    expect(tapped, 'C');
  });

  testWidgets('FirstStepsCard se oculta con todo completo', (t) async {
    await t.pumpWidget(
      _wrap(
        FirstStepsCard(
          steps: [FirstStep(label: 'A', done: true, onTap: () {})],
        ),
      ),
    );
    expect(find.text('Primeros pasos'), findsNothing);
  });

  testWidgets('StaggeredEntry con reducir movimiento es visible al instante', (
    t,
  ) async {
    await t.pumpWidget(
      _wrap(const StaggeredEntry(index: 3, child: Text('hola')), reduce: true),
    );
    final o = t.widget<Opacity>(find.byType(Opacity).first);
    expect(o.opacity, 1.0);
  });
}

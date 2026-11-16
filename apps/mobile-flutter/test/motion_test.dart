import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/widgets/app_motion.dart';
import 'package:coparenting_flutter/widgets/touchable_scale.dart';

Widget _wrap(Widget child, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(body: Center(child: child)),
      ),
    );

double _opacity(WidgetTester t) =>
    t.widget<Opacity>(find.descendant(
            of: find.byType(StaggeredEntry), matching: find.byType(Opacity)))
        .opacity;

void main() {
  testWidgets('StaggeredEntry entra con fundido escalonado', (t) async {
    await t.pumpWidget(_wrap(const Column(children: [
      StaggeredEntry(index: 0, child: Text('a')),
    ])));
    expect(_opacity(t), lessThan(1.0));
    await t.pumpAndSettle();
    expect(_opacity(t), 1.0);
  });

  testWidgets('StaggeredEntry sin movimiento si reducir movimiento', (t) async {
    await t.pumpWidget(
        _wrap(const StaggeredEntry(index: 3, child: Text('a')), reduce: true));
    expect(_opacity(t), 1.0);
  });

  testWidgets('TouchableScale reduce escala al presionar y rebota al soltar',
      (t) async {
    await t.pumpWidget(_wrap(TouchableScale(
      onTap: () {},
      enableHaptic: false,
      child: const SizedBox(width: 80, height: 48, child: Text('x')),
    )));
    final g = await t.startGesture(t.getCenter(find.text('x')));
    await t.pump(const Duration(milliseconds: 150));
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.965);
    await g.up();
    await t.pumpAndSettle();
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
  });

  testWidgets('PressFeedback escala 0.97 al presionar', (t) async {
    await t.pumpWidget(_wrap(const PressFeedback(
        child: SizedBox(width: 80, height: 48, child: Text('y')))));
    final g = await t.startGesture(t.getCenter(find.text('y')));
    await t.pump(const Duration(milliseconds: 150));
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.97);
    await g.up();
    await t.pumpAndSettle();
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
  });
}

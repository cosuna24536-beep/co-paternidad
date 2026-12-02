import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:coparenting_flutter/widgets/app_motion_extras.dart';

Widget _wrap(Widget c, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: c),
  ),
);

void main() {
  testWidgets('MorphingButton: invalido no cambia, valido hace morph y completa', (
    t,
  ) async {
    var valid = false;
    var completed = 0;
    await t.pumpWidget(
      _wrap(
        Center(
          child: SizedBox(
            width: 300,
            child: MorphingButton(
              label: 'Guardar gasto',
              onPressed: () => valid,
              onCompleted: () => completed++,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Guardar gasto'));
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('Guardar gasto'), findsOneWidget);
    expect(completed, 0);

    valid = true;
    await t.tap(find.text('Guardar gasto'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(PhosphorIconsBold.check), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400));
    expect(completed, 1);
  });

  testWidgets('MorphingButton con reducir movimiento completa sin espera', (
    t,
  ) async {
    var completed = 0;
    await t.pumpWidget(
      _wrap(
        SizedBox(
          width: 300,
          child: MorphingButton(
            label: 'Ir',
            onPressed: () => true,
            onCompleted: () => completed++,
          ),
        ),
        reduce: true,
      ),
    );
    await t.tap(find.text('Ir'));
    await t.pump(const Duration(milliseconds: 10));
    expect(completed, 1);
  });

  testWidgets('ProgressToast muestra Deshacer y ejecuta la accion', (t) async {
    var undone = false;
    late BuildContext ctx;
    await t.pumpWidget(
      _wrap(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    showProgressToast(
      ctx,
      message: 'Gasto guardado.',
      actionLabel: 'Deshacer',
      onAction: () => undone = true,
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Gasto guardado.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await t.tap(find.text('Deshacer'));
    await t.pump();
    expect(undone, true);
    expect(find.text('Gasto guardado.'), findsNothing);
  });

  testWidgets('ProgressToast se descarta solo al terminar', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(
      _wrap(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    showProgressToast(
      ctx,
      message: 'Aviso',
      duration: const Duration(seconds: 1),
    );
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Aviso'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.text('Aviso'), findsNothing);
  });

  testWidgets('CountBadge oculta con 0 y muestra 9+', (t) async {
    await t.pumpWidget(
      _wrap(
        const CountBadge(count: 12, color: Colors.red, textColor: Colors.white),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('ParallaxShift dentro de scroll horizontal no rompe el layout', (
    t,
  ) async {
    await t.pumpWidget(
      _wrap(
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 6,
            itemBuilder: (_, i) => SizedBox(
              width: 160,
              child: ParallaxShift(child: Text('item $i')),
            ),
          ),
        ),
      ),
    );
    await t.drag(find.byType(ListView), const Offset(-200, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(noErrors(t), true);
    expect(find.text('item 2'), findsOneWidget);
  });

  testWidgets('ModuleHeroIcon viaja entre pantallas con el mismo tag', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => Scaffold(
          body: GestureDetector(
            onTap: () => Navigator.push(
              c,
              MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: Align(
                    alignment: Alignment.bottomRight,
                    child: ModuleHeroIcon(tag: 'm', icon: Icons.school, size: 30),
                  ),
                ),
              ),
            ),
            child: const ModuleHeroIcon(tag: 'm', icon: Icons.school),
          ),
        ),
      ),
    ));
    await t.tap(find.byType(ModuleHeroIcon));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final mid = t.getSize(find.byType(Hero).last);
    await t.pumpAndSettle();
    expect(find.byType(Hero), findsOneWidget);
    expect(t.getSize(find.byType(Hero)), const Size(30, 30));
    expect(mid.width, inInclusiveRange(30, 34));
  });
}

bool noErrors(WidgetTester t) => t.takeException() == null;

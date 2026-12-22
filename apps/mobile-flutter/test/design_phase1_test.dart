import 'package:coparenting_flutter/widgets/app_empty_state.dart';
import 'package:coparenting_flutter/widgets/app_illustration.dart';
import 'package:coparenting_flutter/widgets/hero_transitions.dart';
import 'package:coparenting_flutter/widgets/success_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todas las ilustraciones y animaciones estan empaquetadas', () async {
    for (final n in [...AppIllustrations.all, ...AppIllustrations.onboarding]) {
      final svg = await rootBundle.loadString(AppIllustrations.path(n));
      expect(svg, contains('<svg'), reason: n);
      expect(svg.toLowerCase(), isNot(contains('#6c63ff')), reason: n);
    }
    for (final a in [kExpenseSuccessAnimation, kSettleSuccessAnimation]) {
      expect(await rootBundle.loadString(a), contains('"layers"'), reason: a);
    }
  });

  testWidgets('estado vacio (sistema unico lineal) conserva frase y accion', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppEmptyState(
            icon: Icons.add,
            illustration: AppIllustrations.expenses,
            title: 'Titulo',
            message: 'Frase',
            actionLabel: 'Accion',
            onAction: () => taps++,
          ),
        ),
      ),
    );
    // Sistema unico lineal: ya no se dibujan ilustraciones, solo el icono.
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byIcon(Icons.add), findsOneWidget);
    await t.tap(find.text('Accion'));
    expect(taps, 1);
  });

  testWidgets('el check de exito se retira solo', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => showSuccessCheck(
              c,
              asset: kExpenseSuccessAnimation,
              label: 'Gasto registrado',
            ),
            child: const Text('ir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('ir'));
    await t.pump();
    expect(find.text('Gasto registrado'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('Gasto registrado'), findsNothing);
  });

  testWidgets('tarjetas repetidas abren detalle sin chocar tags', (t) async {
    Widget card() => const HeroDetailCard(
      detailTitle: 'Detalle',
      detail: Text('completo'),
      child: Text('tarjeta'),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Column(children: [card(), card()])),
      ),
    );
    await t.tap(find.text('tarjeta').first);
    await t.pumpAndSettle();
    expect(find.text('completo'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Hero vuela dentro del navigator anidado y atras lo respeta', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(
                builder: (_) => NestedHeroNavigator(
                  builder: (inner) => TextButton(
                    onPressed: () => Navigator.of(inner).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('visor')),
                      ),
                    ),
                    child: const Text('detalle'),
                  ),
                ),
              ),
            ),
            child: const Text('lista'),
          ),
        ),
      ),
    );
    await t.tap(find.text('lista'));
    await t.pumpAndSettle();
    await t.tap(find.text('detalle'));
    await t.pumpAndSettle();
    expect(find.text('visor'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('detalle'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('lista'), findsOneWidget);
  });

  testWidgets('la hoja con Hero se cierra deslizando', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => showHeroSheet<void>(
              context: c,
              builder: (_) =>
                  const SizedBox(height: 200, child: Text('perfil')),
            ),
            child: const Text('ir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('ir'));
    await t.pumpAndSettle();
    await t.fling(find.text('perfil'), const Offset(0, 200), 1000);
    await t.pumpAndSettle();
    expect(find.text('perfil'), findsNothing);
  });

  testWidgets('tarjeta de evento se anuncia como un solo boton con su texto', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroDetailCard(
            detailTitle: 'Detalle',
            detail: const Text('completo'),
            child: Card(
              child: Row(
                children: [
                  const HeroDetailTarget(child: Text('Cita medica')),
                  IconButton(
                    tooltip: 'Opciones',
                    onPressed: () {},
                    icon: const Icon(Icons.more_vert),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      t.getSemantics(find.text('Cita medica')),
      matchesSemantics(
        label: 'Cita medica',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Cita medica'), findsOneWidget);
    expect(find.byTooltip('Opciones'), findsOneWidget);
    handle.dispose();
  });
}

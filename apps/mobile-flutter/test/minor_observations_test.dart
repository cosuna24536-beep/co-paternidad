import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/screens/calendar_screen.dart';
import 'package:coparenting_flutter/screens/login_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/child_filter_bar.dart';
import 'package:coparenting_flutter/widgets/floating_dock.dart';

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  testWidgets('Registro: etiquetas fijas visibles en reposo', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const RegisterScreen()));
    await t.pump(const Duration(milliseconds: 200));
    final decorators = t
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .map((w) => w.decoration)
        .where((d) => d.labelText != null);
    expect(decorators.length, 1); // registro progresivo: paso 1 = correo
    for (final d in decorators) {
      expect(d.floatingLabelBehavior, FloatingLabelBehavior.always,
          reason: d.labelText);
    }
    await t.enterText(find.byType(TextField).first, 'ana@correo.com');
    await t.pump();
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    final step2 = t
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .map((w) => w.decoration)
        .where((d) => d.labelText != null)
        .toList();
    expect(step2.length, 2);
    for (final d in step2) {
      expect(d.floatingLabelBehavior, FloatingLabelBehavior.always,
          reason: d.labelText);
    }
  });

  testWidgets('Login: mismo patron de etiqueta fija', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const LoginScreen()));
    await t.pump(const Duration(milliseconds: 300));
    final labels = t
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .map((w) => w.decoration)
        .where((d) => d.labelText != null)
        .toList();
    expect(labels, isNotEmpty);
    for (final d in labels) {
      expect(d.floatingLabelBehavior, FloatingLabelBehavior.always);
    }
  });

  testWidgets('Filtro de hijos ocupa todo el ancho disponible', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topLeft,
              child: ChildFilterBar(
                children: const [
                  {'id': '1', 'displayName': 'Sofia'},
                ],
                selectedChildId: null,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final box = find.descendant(
      of: find.byType(ChildFilterBar),
      matching: find.byType(Container),
    );
    expect(t.getSize(box.first).width, 412 - 32);
  });

  testWidgets('Dock: reserva inferior cubre pildora y boton elevado', (t) async {
    late double clearance;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            clearance = FloatingDock.clearance(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(clearance, greaterThanOrEqualTo(88 + 16));
  });

  testWidgets('Calendario Mes: CTA Programar evento siempre visible', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const CalendarScreen()));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('calendar-add-event-cta')), findsOneWidget);
    expect(find.text('Programar evento'), findsWidgets);
  });
}

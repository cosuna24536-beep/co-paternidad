import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/screens/expenses_screen.dart';
import 'package:coparenting_flutter/screens/messages_screen.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';
import 'package:coparenting_flutter/widgets/floating_dock.dart';
import 'package:coparenting_flutter/widgets/quick_actions_sheet.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Widget _app(Widget home) =>
    MaterialApp(theme: AppTheme.lightTheme, home: home);

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  testWidgets('dock: el boton central usa el icono plus', (t) async {
    await t.pumpWidget(
      _app(
        Scaffold(
          bottomNavigationBar: FloatingDock(
            selectedIndex: 0,
            unread: 0,
            onSelected: (_) {},
            onCenterTap: () {},
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    final center = find.byKey(FloatingDock.centerKey);
    expect(
      find.descendant(
        of: center,
        matching: find.byIcon(PhosphorIconsBold.plus),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: center,
        matching: find.byIcon(PhosphorIconsRegular.receipt),
      ),
      findsNothing,
    );
  });

  testWidgets('hoja rapida: Registrar gasto destacado con primarySoft', (
    t,
  ) async {
    await t.pumpWidget(_app(const Scaffold(body: QuickActionsSheet())));
    final tile = t.widget<ListTile>(
      find.widgetWithText(ListTile, 'Registrar gasto'),
    );
    expect(tile.tileColor, AppTheme.primarySoftLight);
    final other = t.widget<ListTile>(
      find.widgetWithText(ListTile, 'Nuevo evento'),
    );
    expect(other.tileColor, isNull);
  });

  testWidgets('Gastos Lista: un solo CTA solido (Agregar gasto 52px)', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const ExpensesScreen()));
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('Lista'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    final cta = find.byKey(const Key('expenses-add-cta'));
    expect(cta, findsOneWidget);
    expect(t.getSize(cta).height, 52);
    expect(find.text('Consultar Balance'), findsNothing);
    // Unico solido: las otras acciones y el empty state son secundarios.
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('Mensajes: Chat Familiar antes que el asistente de IA', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(412, 2000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const MessagesScreen()));
    await t.pump(const Duration(milliseconds: 800));
    final chat = find.textContaining('Chat Familiar');
    final empty = find.text('Aquí empieza su conversación');
    final ai = find.text('Asistente de redacción');
    final first = chat.evaluate().isNotEmpty ? chat : empty;
    expect(first, findsWidgets);
    expect(ai, findsOneWidget);
    expect(
      t.getTopLeft(first.first).dy,
      lessThan(t.getTopLeft(ai.first).dy),
    );
    expect(find.text('Tono BIFF activo'), findsNothing);
  });

  testWidgets('Paywall: CTA fijo inferior con plan y precio seleccionados', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const PaywallScreen()));
    final scaffold = t.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.bottomNavigationBar, isNotNull);
    expect(find.byKey(const Key('paywall-fixed-cta')), findsOneWidget);
    expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
    expect(find.byKey(const Key('paywall-selected-plan')), findsOneWidget);
    expect(find.text('Quizá después'), findsOneWidget);
    expect(find.text('Sin anuncios'), findsOneWidget); // solo en Esencial
    expect(find.text('Ya me suscribí / Actualizar estado'), findsOneWidget);
  });

  testWidgets('Registro: labels persistentes al escribir', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(const RegisterScreen()));
    await t.pump(const Duration(milliseconds: 200));
    Finder labelled(String label) => find.byWidgetPredicate(
          (w) => w is InputDecorator && w.decoration.labelText == label,
        );
    expect(labelled('Correo electrónico'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'ana@correo.com');
    await t.pump();
    expect(find.text('Correo electrónico'), findsOneWidget);
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    for (final label in ['Nombre completo', 'Contraseña']) {
      expect(labelled(label), findsOneWidget, reason: label);
    }
    await t.enterText(find.byType(TextField).first, 'Ana');
    await t.pump();
    expect(find.text('Nombre completo'), findsOneWidget);
  });

  testWidgets('Checklist: un solo CTA dominante y una sola salida', (t) async {
    var dismissed = 0;
    await t.pumpWidget(
      _app(
        Scaffold(
          body: FirstStepsCard(
            onDismiss: () => dismissed++,
            steps: [
              FirstStep(label: 'A', done: true, onTap: () {}),
              FirstStep(label: 'B', done: false, onTap: () {}),
            ],
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.byTooltip('Cerrar'), findsNothing);
    expect(find.byType(IconButton), findsNothing);
    await t.tap(find.text('Recordarme después'));
    expect(dismissed, 1);
  });
}

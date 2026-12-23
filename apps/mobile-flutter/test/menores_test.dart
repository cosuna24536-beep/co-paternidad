import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/demo/demo_mode.dart';
import 'package:coparenting_flutter/demo/demo_overlay.dart';
import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/screens/login_screen.dart';
import 'package:coparenting_flutter/screens/p2p_chat_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_notice.dart';
import 'package:coparenting_flutter/widgets/child_filter_bar.dart';
import 'package:coparenting_flutter/widgets/option_choice.dart';

final _navKey = GlobalKey<NavigatorState>();

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({'cpmx_onboarding_tour_seen': true});
    FlutterSecureStorage.setMockInitialValues({});
    DemoMode.instance.exit();
    DemoStore.instance.debugResetMemory();
  });

  tearDown(() {
    DemoMode.instance.exit();
    DemoStore.instance.debugResetMemory();
    authService.debugSetSession(null, null);
  });

  group('1. Avisos: toast unico de app_notice', () {
    testWidgets('showAppToast muestra texto y conserva la accion', (t) async {
      var pressed = 0;
      await t.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showAppToast(
                  c,
                  'No se pudo enviar el gasto. Quedo como borrador.',
                  duration: const Duration(seconds: 8),
                  action: SnackBarAction(
                    label: 'Reintentar',
                    onPressed: () => pressed++,
                  ),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(
        find.text('No se pudo enviar el gasto. Quedo como borrador.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      await t.tap(find.text('Reintentar'));
      expect(pressed, 1);
    });

    testWidgets('el toast se anuncia como region viva', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showAppToast(c, 'Liquidacion registrada.'),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      final node = t.getSemantics(find.text('Liquidacion registrada.'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    test('gastos, ajustes y calendario ya no usan SnackBar directo', () {
      for (final f in [
        'expenses_screen.dart',
        'settings_screen.dart',
        'calendar_screen.dart',
      ]) {
        final s = File('lib/screens/$f').readAsStringSync();
        expect(s.contains('showSnackBar'), isFalse, reason: f);
        expect(
          RegExp(r'showAppToast(Via)?\([^;]*\$e', dotAll: true).hasMatch(s),
          isFalse,
          reason: '$f muestra excepcion cruda',
        );
      }
    });
  });

  group('2a. Tipo de registro legal en chips', () {
    const types = [
      OptionChoiceItem('acta_nacimiento', 'Acta de Nacimiento'),
      OptionChoiceItem('pasaporte', 'Pasaporte / Visa'),
      OptionChoiceItem('seguro', 'Póliza de Seguro'),
      OptionChoiceItem('convenio', 'Convenio Legal'),
      OptionChoiceItem('otro', 'Otro registro'),
    ];

    testWidgets('tocar un chip cambia el valor, que conserva su formato', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var value = 'acta_nacimiento';
      await t.pumpWidget(
        _app(
          Scaffold(
            body: StatefulBuilder(
              builder: (c, setS) => SingleChildScrollView(
                child: OptionChoice<String>(
                  label: 'Tipo de registro',
                  value: value,
                  options: types,
                  onChanged: (v) => setS(() => value = v),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(ChoiceChip), findsNWidgets(5));
      await t.tap(find.text('Convenio Legal'));
      await t.pump();
      expect(value, 'convenio');
      await t.tap(find.text('Otro registro'));
      await t.pump();
      expect(value, 'otro');
      expect(t.takeException(), isNull);
    });

    testWidgets('el seleccionado se anuncia como seleccionado', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        _app(
          Scaffold(
            body: OptionChoice<String>(
              label: 'Tipo de registro',
              value: 'seguro',
              options: types,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(
        t.getSemantics(find.byKey(const ValueKey('option-seguro'))),
        matchesSemantics(
          label: 'Póliza de Seguro',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    test('la pantalla usa OptionChoice con los 5 valores de siempre', () {
      final s = File('lib/screens/legal_documents_screen.dart')
          .readAsStringSync();
      expect(s, contains('OptionChoice<String>'));
      for (final v in [
        'acta_nacimiento',
        'pasaporte',
        'seguro',
        'convenio',
        'otro',
      ]) {
        expect(s, contains("OptionChoiceItem('$v'"));
      }
    });
  });

  group('2b. Filtro de hijo en Salud en chips bajo el AppBar', () {
    final kids = [
      {'id': 'c1', 'displayName': 'Emilia'},
      {'id': 'c2', 'displayName': 'Leo'},
    ];

    testWidgets('tocar un chip cambia el filtro y se anuncia seleccionado', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      String? selected = 'c1';
      await t.pumpWidget(
        _app(
          Scaffold(
            body: StatefulBuilder(
              builder: (c, setS) => ChildFilterBar(
                children: kids,
                selectedChildId: selected,
                showAllOption: false,
                onSelected: (id) => setS(() => selected = id),
              ),
            ),
          ),
        ),
      );
      // Sin "Todos": el expediente siempre es de un hijo/a.
      expect(find.text('Todos'), findsNothing);
      expect(
        t.getSemantics(find.bySemanticsLabel(RegExp('Filtrar por Emilia'))),
        matchesSemantics(
          label: 'Filtrar por Emilia',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      await t.tap(find.text('Leo'));
      await t.pump(const Duration(milliseconds: 400));
      expect(selected, 'c2');
      expect(
        t.getSemantics(find.bySemanticsLabel(RegExp('Filtrar por Leo'))),
        matchesSemantics(
          label: 'Filtrar por Leo',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    test('Salud pone la fila de chips bajo el AppBar solo con 2+ hijos', () {
      final s = File('lib/screens/medical_record_screen.dart')
          .readAsStringSync();
      expect(s, contains('ChildFilterBar('));
      expect(s, contains('showAllOption: false'));
      expect(s, contains('if (_children.length > 1)'));
      expect(s.contains('DropdownButton<String>('), isFalse);
    });
  });

  group('3. Validar al salir en login y registro', () {
    Future<void> openRegister(WidgetTester t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const RegisterScreen()));
      await t.pump(const Duration(milliseconds: 200));
    }

    Future<void> leaveField(WidgetTester t) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
    }

    testWidgets('registro: campo no tocado no muestra error al inicio', (
      t,
    ) async {
      await openRegister(t);
      expect(find.textContaining('Falta el correo'), findsNothing);
      expect(find.textContaining('parece incompleto'), findsNothing);
    });

    testWidgets('registro: salir con correo invalido muestra el mensaje y '
        'corregirlo lo limpia', (t) async {
      await openRegister(t);
      await t.tap(find.byType(TextField));
      await t.pump();
      await t.enterText(find.byType(TextField), 'ana@correo');
      await t.pump();
      // Escribiendo no se muestra nada.
      expect(find.textContaining('parece incompleto'), findsNothing);
      await leaveField(t);
      expect(find.textContaining('parece incompleto'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      expect(find.textContaining('parece incompleto'), findsNothing);
    });

    testWidgets('registro: avanzar con correo valido no deja error y el '
        'paso 2 no valida campos no visitados', (t) async {
      await openRegister(t);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      expect(find.textContaining('Falta tu nombre'), findsNothing);
      expect(find.textContaining('Falta la contraseña'), findsNothing);
      expect(find.textContaining('parece incompleto'), findsNothing);
      // Tocar el nombre y salir sin escribir si lo valida.
      await t.tap(find.widgetWithText(TextField, 'Nombre completo'));
      await t.pump();
      await leaveField(t);
      expect(find.textContaining('Falta tu nombre'), findsOneWidget);
      expect(find.textContaining('Falta la contraseña'), findsNothing);
    });

    testWidgets('registro: conserva teclado de correo y autofill', (t) async {
      await openRegister(t);
      final f = t.widget<TextField>(find.byType(TextField));
      expect(f.keyboardType, TextInputType.emailAddress);
      expect(f.autofillHints, contains(AutofillHints.email));
    });

    testWidgets('login: no muestra error al inicio; salir vacio lo muestra y '
        'escribir lo limpia', (t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const LoginScreen()));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Falta el correo'), findsNothing);
      final email = find.widgetWithText(TextField, 'Correo electrónico');
      await t.tap(email);
      await t.pump();
      await leaveField(t);
      expect(find.textContaining('Falta el correo'), findsOneWidget);
      await t.enterText(email, 'ana@correo.com');
      await t.pump();
      expect(find.textContaining('Falta el correo'), findsNothing);
      // Mensaje neutro: no revela si la cuenta existe.
      expect(
        find.text('Falta el correo. Escríbelo para entrar.'),
        findsNothing,
      );
    });
  });

  group('4. Otro progenitor en lugar de Co-padre', () {
    testWidgets('burbuja del chat: badge nuevo y sin el texto anterior', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      DemoMode.instance.enter();
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: _navKey,
          theme: AppTheme.lightTheme,
          builder: (c, child) =>
              DemoShell(navigatorKey: _navKey, child: child),
          home: const P2pChatScreen(),
        ),
      );
      await _settle(t);
      expect(find.text('Otro progenitor'), findsWidgets);
      expect(find.text('Co-padre'), findsNothing);
      // Sin anuncio duplicado: cada burbuja ajena lleva un solo badge.
      final badges = find.text('Otro progenitor').evaluate().length;
      final others = find.byType(Wrap).evaluate().length;
      expect(badges, lessThanOrEqualTo(others));
    });

    test('ningun texto visible del cliente dice Co-padre', () {
      final offenders = <String>[];
      for (final e in Directory('lib').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.dart')) continue;
        final lines = e.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = lines[i];
          if (l.trimLeft().startsWith('//') || l.trimLeft().startsWith('///')) {
            continue;
          }
          if (l.contains('keywords:')) continue; // sinonimos de busqueda
          if (RegExp('co-?(padre|madre)', caseSensitive: false).hasMatch(l)) {
            offenders.add('${e.path}:${i + 1}');
          }
        }
      }
      expect(offenders, isEmpty);
    });
  });
}

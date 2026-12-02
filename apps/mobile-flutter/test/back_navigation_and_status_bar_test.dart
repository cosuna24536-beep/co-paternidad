import 'package:coparenting_flutter/screens/login_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/onboarding_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_palettes.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await themeService.setPalette(AppPalettes.oceano);
  });

  List<Widget> fakeTabs(BuildContext Function() contextRef, ValueSetter<BuildContext> onBuild) =>
      [
        Builder(
          builder: (ctx) {
            onBuild(ctx);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Pantalla Inicio'),
                TextButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('Detalle prueba')),
                    ),
                  ),
                  child: const Text('Abrir detalle'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Diálogo prueba'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx),
                          child: const Text('Cerrar'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('Abrir diálogo'),
                ),
              ],
            );
          },
        ),
        const Center(child: Text('Pantalla Calendario')),
        Builder(
          builder: (ctx) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Pantalla Gastos'),
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: ctx,
                  builder: (_) => const SizedBox(
                    height: 160,
                    child: Center(child: Text('Hoja inferior gasto')),
                  ),
                ),
                child: const Text('Abrir hoja'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('Detalle gasto')),
                  ),
                ),
                child: const Text('Abrir detalle gasto'),
              ),
            ],
          ),
        ),
        const Center(child: Text('Pantalla Mensajes')),
      ];

  group('Barra de estado en Registro, Login y Onboarding', () {
    testWidgets('RegisterScreen aplica iconos oscuros en claro y claros en oscuro', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('register-light'),
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final lightRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.ancestor(
          of: find.byType(Scaffold),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ).first,
      );
      expect(lightRegion.value.statusBarColor, Colors.transparent);
      expect(lightRegion.value.statusBarIconBrightness, Brightness.dark);
      expect(lightRegion.value.statusBarBrightness, Brightness.light);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.systemOverlayStyle?.statusBarIconBrightness, Brightness.dark);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('register-dark'),
          theme: AppTheme.darkTheme,
          home: const RegisterScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final darkRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.ancestor(
          of: find.byType(Scaffold),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ).first,
      );
      expect(darkRegion.value.statusBarColor, Colors.transparent);
      expect(darkRegion.value.statusBarIconBrightness, Brightness.light);
      expect(darkRegion.value.statusBarBrightness, Brightness.dark);
    });

    testWidgets('LoginScreen y OnboardingScreen aplican SystemUiOverlayStyle coherente', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      for (final screen in [const LoginScreen(), const OnboardingScreen()]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${screen.runtimeType}-light'),
            theme: AppTheme.lightTheme,
            home: screen,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final lightRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: find.byType(Scaffold),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ).first,
        );
        expect(lightRegion.value.statusBarIconBrightness, Brightness.dark);

        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${screen.runtimeType}-dark'),
            theme: AppTheme.darkTheme,
            home: screen,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final darkRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: find.byType(Scaffold),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ).first,
        );
        expect(darkRegion.value.statusBarIconBrightness, Brightness.light);
      }
    });

    testWidgets('OnboardingScreen retrocede a lámina anterior con botón atrás', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const OnboardingScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido a\nCoParenting MX'), findsOneWidget);

      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Organización\nTotal'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido a\nCoParenting MX'), findsOneWidget);
    });
  });

  group('Botón atrás del sistema en MainScreen', () {
    testWidgets('pestañas secundarias retroceden en historial hasta Inicio sin salir', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      var exitCalls = 0;
      late BuildContext homeCtx;
      final tabs = fakeTabs(() => homeCtx, (c) => homeCtx = c);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainScreen(
            screensOverride: tabs,
            onExitApp: () async => exitCalls++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Inicio'), findsOneWidget);

      await tester.tap(find.text('Calendario'));
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Calendario'), findsOneWidget);

      await tester.tap(find.text('Gastos'));
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Gastos'), findsOneWidget);

      await tester.tap(find.text('Mensajes'));
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Mensajes'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Gastos'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Calendario'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Inicio'), findsOneWidget);
      expect(exitCalls, 0);
    });

    testWidgets('diálogo, hoja inferior y detalle cierran primero antes de cambiar pestaña', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      var exitCalls = 0;
      late BuildContext homeCtx;
      final tabs = fakeTabs(() => homeCtx, (c) => homeCtx = c);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainScreen(
            screensOverride: tabs,
            onExitApp: () async => exitCalls++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir diálogo'));
      await tester.pumpAndSettle();
      expect(find.text('Diálogo prueba'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Diálogo prueba'), findsNothing);
      expect(find.text('Pantalla Inicio'), findsOneWidget);
      expect(exitCalls, 0);

      await tester.tap(find.text('Gastos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir hoja'));
      await tester.pumpAndSettle();
      expect(find.text('Hoja inferior gasto'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hoja inferior gasto'), findsNothing);
      expect(find.text('Pantalla Gastos'), findsOneWidget);

      await tester.tap(find.text('Abrir detalle gasto'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle gasto'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Detalle gasto'), findsNothing);
      expect(find.text('Pantalla Gastos'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Inicio'), findsOneWidget);
      expect(exitCalls, 0);
    });

    testWidgets('Inicio pide doble toque dentro de 2 s y limpia historial al tocar Inicio', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      var exitCalls = 0;
      var now = DateTime(2026, 12, 2, 12, 0, 0);
      late BuildContext homeCtx;
      final tabs = fakeTabs(() => homeCtx, (c) => homeCtx = c);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainScreen(
            screensOverride: tabs,
            onExitApp: () async => exitCalls++,
            nowProvider: () => now,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ir a Gastos y luego tocar Inicio directamente limpia el historial.
      await tester.tap(find.text('Gastos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inicio'));
      await tester.pumpAndSettle();
      expect(find.text('Pantalla Inicio'), findsOneWidget);

      // 1er atrás en Inicio: muestra aviso sin salir.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(MainScreen.exitPromptMessage), findsOneWidget);
      expect(exitCalls, 0);

      // Si pasan > 2 s, el siguiente atrás renueva el aviso y no sale.
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(MainScreen.exitPromptMessage), findsOneWidget);
      expect(exitCalls, 0);

      // Segundo toque dentro de 2 s: cierra el aviso y sale.
      now = now.add(const Duration(seconds: 1));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(MainScreen.exitPromptMessage), findsNothing);
      expect(exitCalls, 1);
    });
  });
}

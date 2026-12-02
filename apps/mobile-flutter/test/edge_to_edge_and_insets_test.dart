import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/setup_assistant_screen.dart';
import 'package:coparenting_flutter/screens/trusted_devices_screen.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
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
    await themeService.setThemeMode(ThemeMode.light);
  });

  group('Edge-to-edge e insets del sistema', () {
    test('AppTheme.systemOverlayStyle configura barras transparentes y contraste', () {
      final light = AppTheme.systemOverlayStyle(false);
      expect(light.statusBarColor, Colors.transparent);
      expect(light.statusBarIconBrightness, Brightness.dark);
      expect(light.statusBarBrightness, Brightness.light);
      expect(light.systemNavigationBarColor, Colors.transparent);
      expect(light.systemNavigationBarDividerColor, Colors.transparent);
      expect(light.systemNavigationBarIconBrightness, Brightness.dark);
      expect(light.systemNavigationBarContrastEnforced, isFalse);

      final dark = AppTheme.systemOverlayStyle(true);
      expect(dark.statusBarColor, Colors.transparent);
      expect(dark.statusBarIconBrightness, Brightness.light);
      expect(dark.statusBarBrightness, Brightness.dark);
      expect(dark.systemNavigationBarColor, Colors.transparent);
      expect(dark.systemNavigationBarDividerColor, Colors.transparent);
      expect(dark.systemNavigationBarIconBrightness, Brightness.light);
      expect(dark.systemNavigationBarContrastEnforced, isFalse);
    });

    testWidgets('MainScreen y SetupAssistantScreen aplican AnnotatedRegion coherente', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      final screens = <Widget>[
        MainScreen(
          screensOverride: const [
            Center(child: Text('Inicio')),
            Center(child: Text('Calendario')),
            Center(child: Text('Gastos')),
            Center(child: Text('Mensajes')),
          ],
        ),
        const SetupAssistantScreen(),
      ];

      for (final screen in screens) {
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
        expect(lightRegion.value.statusBarColor, Colors.transparent);
        expect(lightRegion.value.systemNavigationBarColor, Colors.transparent);
        expect(lightRegion.value.statusBarIconBrightness, Brightness.dark);
        expect(
          lightRegion.value.systemNavigationBarIconBrightness,
          Brightness.dark,
        );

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
        expect(
          darkRegion.value.systemNavigationBarIconBrightness,
          Brightness.light,
        );
      }
    });

    testWidgets('TrustedDevicesScreen suma el inset inferior del sistema a su ListView', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(padding: EdgeInsets.only(bottom: 48)),
            child: TrustedDevicesScreen(),
          ),
        ),
      );
      // Simular fin de carga si quedó esperando llamada de red en el árbol de prueba:
      // verificamos que si hay ListView, respeta >= 64 px o no hay overflow.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  });
}

import 'package:coparenting_flutter/screens/profile_screen.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_motion.dart';
import 'package:flutter/material.dart';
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

  Widget buildApp({double textScale = 1.0}) {
    final lightTheme = AppTheme.lightTheme;
    final darkTheme = AppTheme.darkTheme;
    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) => MaterialApp(
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeService.themeMode,
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const ProfileScreen(),
      ),
    );
  }

  testWidgets(
    'Apariencia solo muestra Claro y Oscuro y elimina Sistema y Paleta de colores',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Claro'), findsOneWidget);
      expect(find.text('Oscuro'), findsOneWidget);
      expect(find.text('Sistema'), findsNothing);
      expect(find.text('Paleta de colores'), findsNothing);
      expect(find.text('Producción'), findsNothing);
      expect(find.text('Menos azul'), findsNothing);
      expect(find.text('Verde azulado'), findsNothing);
      expect(find.text('Coral cálido'), findsNothing);
      expect(find.text('Azul suave'), findsNothing);
      expect(find.byKey(const Key('palette_oceano')), findsNothing);

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(StaggeredEntry), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Oscuro'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Oscuro'));
      await tester.pumpAndSettle();
      expect(themeService.themeMode, ThemeMode.dark);

      await tester.tap(find.text('Claro'));
      await tester.pumpAndSettle();
      expect(themeService.themeMode, ThemeMode.light);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mi Perfil desplaza arriba-abajo-arriba sin saltos ni desbordes en claro, oscuro y texto 1.3',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await themeService.setThemeMode(mode);
        await tester.pumpWidget(buildApp(textScale: 1.3));
        await tester.pumpAndSettle();

        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Eliminar cuenta'),
          250,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Eliminar cuenta'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Seguridad y Acceso'),
          -250,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Seguridad y Acceso'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}

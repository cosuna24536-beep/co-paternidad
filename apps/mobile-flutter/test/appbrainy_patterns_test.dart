import 'package:coparenting_flutter/models/plan_pricing.dart';
import 'package:coparenting_flutter/models/settings_search.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/screens/register_screen.dart';
import 'package:coparenting_flutter/screens/settings_screen.dart';
import 'package:coparenting_flutter/services/purchases_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

Package _pkg(String id, PackageType type, double price, String priceString) =>
    Package(
      id,
      type,
      StoreProduct('sku_$id', 'Suscripción', 'sku_$id', price, priceString, 'MXN'),
      const PresentedOfferingContext('default', null, null),
    );

StorePackagesResult _store() => StorePackagesResult(packages: {
      'essential': _pkg(r'$rc_monthly', PackageType.monthly, 69, r'$69.00'),
      'essential_yearly':
          _pkg('essential_annual', PackageType.annual, 599, r'$599.00'),
      'plus_monthly': _pkg('plus_monthly', PackageType.monthly, 119, r'$119.00'),
      'plus_yearly': _pkg(r'$rc_annual', PackageType.annual, 899, r'$899.00'),
    });

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);
  GoogleFonts.config.allowRuntimeFetching = false;

  group('1. Registro progresivo', () {
    Future<void> open(WidgetTester t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const RegisterScreen()));
      await t.pump(const Duration(milliseconds: 200));
    }

    testWidgets('paso 1 pide solo el correo', (t) async {
      await open(t);
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Nombre completo'), findsNothing);
      expect(find.text('Contraseña'), findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets('validacion del paso 1: vacio y correo invalido', (t) async {
      await open(t);
      // Vacio: boton deshabilitado y motivo visible (sin tocar nada).
      expect(find.text('Escribe tu correo para continuar'), findsOneWidget);
      final btn = t.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Continuar'),
      );
      expect(btn.onPressed, isNull);
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'ana@');
      await t.pump();
      expect(find.text('Escribe tu correo para continuar'), findsNothing);
      await t.tap(find.text('Continuar'));
      await t.pump();
      expect(find.textContaining('parece incompleto'), findsWidgets);
      expect(find.text('Paso 1 de 2'), findsOneWidget);
    });

    testWidgets('avanza al paso 2 con nombre y contrasena', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      expect(find.text('Nombre completo'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsNothing);
      expect(find.text('Registrarse'), findsOneWidget);
      expect(find.text('Atrás'), findsOneWidget);
    });

    testWidgets('validacion del paso 2 queda en ese paso', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      // Sin nombre ni contrasena: deshabilitado, con motivo; sigue en paso 2.
      expect(find.text('Escribe tu nombre para registrarte'), findsOneWidget);
      expect(
        t.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Registrarse'),
        ).onPressed,
        isNull,
      );
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Ana Pérez');
      await t.pump();
      expect(find.text('Crea una contraseña para registrarte'), findsOneWidget);
      expect(find.text('Escribe tu nombre para registrarte'), findsNothing);
    });

    testWidgets('atras conserva los datos escritos', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Ana Pérez');
      await t.enterText(find.byType(TextField).last, 'secreto123');
      await t.tap(find.text('Atrás'));
      await t.pumpAndSettle();
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      expect(find.text('ana@correo.com'), findsOneWidget);
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      expect(find.text('Ana Pérez'), findsOneWidget);
      final pass = t.widget<TextField>(find.byType(TextField).last);
      expect(pass.controller!.text, 'secreto123');
    });

    testWidgets('el boton atras del sistema vuelve al paso 1', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Paso 1 de 2'), findsOneWidget);
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('con reducir movimiento el cambio de paso es inmediato',
        (t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const RegisterScreen(),
      ));
      await t.pump();
      await t.enterText(find.byType(TextField), 'ana@correo.com');
      await t.pump();
      await t.tap(find.text('Continuar'));
      await t.pump();
      expect(find.text('Paso 2 de 2'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsNothing);
    });
  });

  group('4. Paywall: total en el boton', () {
    Future<void> open(WidgetTester t, {StorePackagesResult? store}) async {
      await t.binding.setSurfaceSize(const Size(412, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(PaywallScreen(
        loadStorePackages: store == null
            ? () async => const StorePackagesResult(packages: {})
            : () async => store,
      )));
      await t.pumpAndSettle();
    }

    testWidgets('mensual: plan + precio de tienda + periodo', (t) async {
      await open(t, store: _store());
      await t.tap(find.text('Plus IA'));
      await t.pumpAndSettle();
      expect(find.text('Comienza gratis · Plus IA'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('paywall-fixed-cta')),
          matching: find.text('7 días gratis, luego \$119.00 MXN / mes'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('anual: monto anual completo, sin equivalente mensual',
        (t) async {
      await open(t, store: _store());
      await t.tap(find.textContaining('Anual'));
      await t.pumpAndSettle();
      expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
      expect(find.text('7 días gratis, luego \$599.00 MXN / año'),
          findsOneWidget);
      await t.tap(find.text('Plus IA'));
      await t.pumpAndSettle();
      expect(find.text('7 días gratis, luego \$899.00 MXN / año'),
          findsOneWidget);
    });

    testWidgets('semantics del boton incluye precio completo', (t) async {
      final h = t.ensureSemantics();
      await open(t, store: _store());
      await t.tap(find.text('Plus IA'));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(
            r'Comienza gratis, Plus IA, 7 días gratis, luego \$119\.00 MXN / mes')),
        findsOneWidget,
      );
      h.dispose();
    });

    testWidgets('sin precio de tienda: boton sin importe inventado', (t) async {
      await open(t);
      expect(find.text('Comienza gratis · Esencial'), findsOneWidget);
      expect(find.byKey(const Key('paywall-cta-price')), findsNothing);
    });

    test('paywallCtaPriceLine devuelve null fuera de tienda', () {
      final fb = ResolvedPlanPrice.fromPackageOrFallback('plus_monthly', null);
      expect(paywallCtaPriceLine(fb, yearly: false), isNull);
    });

    testWidgets('texto grande 1.3 no desborda el boton', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: PaywallScreen(loadStorePackages: () async => _store()),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('paywall-cta-price')), findsOneWidget);
    });
  });

  group('6. Buscador de Ajustes', () {
    test('normaliza acentos y mayusculas', () {
      expect(normalizeSearchText('Régimen ÑANDÚ'), 'regimen nandu');
    });

    test('filtra por titulo, grupo y palabras clave', () {
      final r = filterSettingsEntries('FESTIVOS', hasFamily: true);
      expect(r.map((e) => e.id), contains('regimen'));
      expect(filterSettingsEntries('regimen', hasFamily: true).map((e) => e.id),
          contains('regimen'));
      expect(filterSettingsEntries('pdf', hasFamily: true).map((e) => e.id),
          containsAll(['reportes', 'expediente']));
      expect(filterSettingsEntries('', hasFamily: true), isEmpty);
    });

    test('sin familia oculta entradas que requieren familia', () {
      expect(filterSettingsEntries('festivos', hasFamily: false), isEmpty);
      expect(filterSettingsEntries('plan', hasFamily: false), isNotEmpty);
    });

    testWidgets('campo con etiqueta persistente y secciones intactas', (t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      final decorator = t.widget<InputDecorator>(find.descendant(
        of: find.byKey(const Key('settings-search-field')),
        matching: find.byType(InputDecorator),
      ));
      expect(decorator.decoration.labelText, 'Buscar en ajustes');
      expect(decorator.decoration.floatingLabelBehavior,
          FloatingLabelBehavior.always);
      expect(find.text('Administración de Familia'), findsOneWidget);
      expect(find.text('Suscripción'), findsOneWidget);
    });

    testWidgets('escribir lista resultados; tocar uno vuelve a las secciones',
        (t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(find.byKey(const Key('settings-search-field')), 'pdf');
      await t.pump();
      expect(find.byKey(const Key('settings-result-reportes')), findsOneWidget);
      expect(
          find.byKey(const Key('settings-result-expediente')), findsOneWidget);
      expect(find.text('Administración de Familia'), findsNothing);
      await t.tap(find.byKey(const Key('settings-result-expediente')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      expect(find.byKey(const Key('settings-result-expediente')), findsNothing);
      expect(find.text('Reportes y Documentación de Apoyo'), findsOneWidget);
      expect(find.text('Expediente de Custodia y Turnos (PDF)'),
          findsOneWidget);
    });

    testWidgets('tocar un resultado lejano hace scroll hasta la seccion',
        (t) async {
      await t.binding.setSurfaceSize(const Size(412, 500));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(
          find.byKey(const Key('settings-search-field')), 'check-in');
      await t.pump();
      await t.tap(find.byKey(const Key('settings-result-checkin')));
      await t.pump();
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      final offsets = t
          .stateList<ScrollableState>(find.byType(Scrollable))
          .map((s) => s.position.pixels);
      expect(offsets.any((o) => o > 0), isTrue);
      final top = t.getTopLeft(find.text('Funciones familiares compartidas')).dy;
      expect(top, greaterThanOrEqualTo(0));
      expect(top, lessThan(500));
    });

    testWidgets('sin resultados muestra estado vacio claro', (t) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(
          find.byKey(const Key('settings-search-field')), 'zzzxyz');
      await t.pump();
      expect(find.byKey(const Key('settings-search-empty')), findsOneWidget);
      expect(find.textContaining('No encontramos ajustes'), findsOneWidget);
      await t.tap(find.byTooltip('Borrar búsqueda'));
      await t.pump();
      expect(find.byKey(const Key('settings-search-empty')), findsNothing);
      expect(find.text('Suscripción'), findsOneWidget);
    });
  });
}

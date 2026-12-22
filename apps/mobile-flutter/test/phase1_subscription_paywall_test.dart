import 'dart:io';

import 'package:coparenting_flutter/models/plan_pricing.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/screens/subscription_confirmation_screen.dart';
import 'package:coparenting_flutter/services/purchases_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

Package _buildStorePackage({
  required String packageId,
  required PackageType type,
  required String productId,
  required double price,
  required String priceString,
  String currencyCode = 'MXN',
}) {
  return Package(
    packageId,
    type,
    StoreProduct(
      productId,
      'Suscripción familiar',
      productId,
      price,
      priceString,
      currencyCode,
    ),
    const PresentedOfferingContext('default', null, null),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SubscriptionConfirmationScreen', () {
    testWidgets('muestra estado activo con textos exactos', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SubscriptionConfirmationScreen(
            planName: 'Plus IA',
            amountText: '\$119.00',
            currencyCode: 'MXN',
            periodLabel: 'mes',
          ),
        ),
      );

      expect(find.text('Tu suscripción está activa'), findsOneWidget);
      expect(
        find.text(
          'Google Play confirmó tu suscripción a Plus IA. El importe es \$119.00 MXN por mes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Administrar suscripción'), findsOneWidget);
      expect(
        find.text(
          'Puedes consultar la renovación, actualizar el método de pago o cancelar desde Google Play',
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('muestra estado de verificación mientras consulta Google Play', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SubscriptionConfirmationScreen(
            planName: 'Plus IA',
            amountText: '\$899.00',
            currencyCode: 'MXN',
            periodLabel: 'año',
            initialPhase: SubscriptionConfirmationPhase.verifying,
          ),
        ),
      );

      expect(
        find.text(
          'Estamos verificando tu suscripción con Google Play. Esto puede tardar unos momentos. No vuelvas a comprar…',
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets(
      'si no se puede abrir Google Play muestra estado sin confirmar, nunca éxito inventado',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SubscriptionConfirmationScreen(
              planName: 'Plus IA',
              amountText: '\$119.00',
              currencyCode: 'MXN',
              periodLabel: 'mes',
              onOpenGooglePlay: (_) async => false,
            ),
          ),
        );

        await t.tap(find.text('Administrar suscripción'));
        await t.pumpAndSettle();

        expect(find.text('No pudimos confirmar el cambio'), findsOneWidget);
        expect(
          find.text(
            'Revisa el estado de tu suscripción en Google Play. No podemos confirmar si se canceló todavía',
          ),
          findsOneWidget,
        );
        expect(find.text('Volver a Google Play'), findsOneWidget);
        expect(find.text('Cerrar'), findsOneWidget);
        expect(find.text('Cancelación confirmada'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'al regresar de gestión con cancelación confirmada muestra fecha real',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SubscriptionConfirmationScreen(
              planName: 'Plus IA',
              amountText: '\$899.00',
              currencyCode: 'MXN',
              periodLabel: 'año',
              onOpenGooglePlay: (_) async => true,
              onVerifyStatus: () async => SubscriptionVerificationResult(
                outcome: ManageReturnOutcome.cancelledConfirmed,
                accessEndsAt: DateTime(2027, 1, 15),
              ),
            ),
          ),
        );

        await t.tap(find.text('Administrar suscripción'));
        await t.pump();
        expect(
          find.textContaining('Estamos verificando tu suscripción'),
          findsOneWidget,
        );

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();

        expect(find.text('Cancelación confirmada'), findsOneWidget);
        expect(
          find.text(
            'Tu suscripción no se renovará. El acceso a Plus IA termina el 15 de enero de 2027',
          ),
          findsOneWidget,
        );
        expect(find.text('Cerrar'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'al regresar sin cambios no muestra cancelación realizada',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SubscriptionConfirmationScreen(
              planName: 'Esencial',
              amountText: '\$69.00',
              currencyCode: 'MXN',
              periodLabel: 'mes',
              onOpenGooglePlay: (_) async => true,
              onVerifyStatus: () async => const SubscriptionVerificationResult(
                outcome: ManageReturnOutcome.unchanged,
              ),
            ),
          ),
        );

        await t.tap(find.text('Administrar suscripción'));
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();

        expect(find.text('Cancelación confirmada'), findsNothing);
        expect(find.textContaining('Cancelación realizada'), findsNothing);
        expect(
          find.text(
            'No se confirmó ningún cambio en tu suscripción. Puedes volver a Google Play para revisarla.',
          ),
          findsOneWidget,
        );
        expect(find.text('Volver a Google Play'), findsOneWidget);
        expect(find.text('Cerrar'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      'sin desbordes a 360x800 con TextScaler 1.3 en claro y oscuro',
      (t) async {
        await t.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => t.binding.setSurfaceSize(null));

        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          await t.pumpWidget(
            MaterialApp(
              theme: theme,
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: const SubscriptionConfirmationScreen(
                  planName: 'Plus IA',
                  amountText: '\$899.00',
                  currencyCode: 'MXN',
                  periodLabel: 'año',
                ),
              ),
            ),
          );
          await t.pump();
          expect(t.takeException(), isNull);
        }
      },
    );
  });

  group('PaywallScreen precios de tienda, fallback y medidor IA', () {
    testWidgets(
      'usa precios fallback cuando la tienda no responde y muestra explicación anual y medidor IA',
      (t) async {
        await t.binding.setSurfaceSize(const Size(412, 2600));
        addTearDown(() => t.binding.setSurfaceSize(null));

        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PaywallScreen(
              loadStorePackages: () async => const StorePackagesResult(
                packages: {},
                errorMessage: 'Sin conexión con tienda',
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Plus IA'));
        await t.pumpAndSettle();

        expect(find.text('\$119 MXN'), findsOneWidget);
        expect(find.text('\$69 MXN'), findsOneWidget);
        expect(
          find.text(
            'La suscripción es por familia. El otro progenitor se une sin comprar una segunda suscripción.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('10 consultas IA por familia al mes'),
          findsOneWidget,
        );
        expect(
          find.text('40 consultas IA al mes · 4× Esencial'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Las 40 consultas mensuales se comparten entre ambos hogares. Si se agotan, las demás funciones del plan siguen disponibles y el límite se renueva el siguiente mes.',
          ),
          findsOneWidget,
        );
        expect(find.text('Día 7'), findsOneWidget);

        await t.tap(find.textContaining('Anual'));
        await t.pumpAndSettle();

        expect(find.text('\$899 MXN'), findsOneWidget);
        expect(find.text('\$599 MXN'), findsOneWidget);
        expect(
          find.text(
            'Equivale a 74,92 MXN al mes · ahorro de 529 MXN frente a doce pagos mensuales',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Equivale a 49,92 MXN al mes · ahorro de 229 MXN frente a doce pagos mensuales',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'El importe de 899 MXN corresponde al año completo. El equivalente mensual es informativo; no es un cobro mensual.',
          ),
          findsOneWidget,
        );

        await t.tap(find.text('Esencial'));
        await t.pumpAndSettle();

        expect(
          find.text(
            'El importe de 599 MXN corresponde al año completo. El equivalente mensual es informativo; no es un cobro mensual.',
          ),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      },
    );

    testWidgets('usa storeProduct.priceString cuando la tienda responde', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(412, 2600));
      addTearDown(() => t.binding.setSurfaceSize(null));

      final packages = <String, Package>{
        'plus_monthly': _buildStorePackage(
          packageId: 'plus_monthly',
          type: PackageType.monthly,
          productId: 'plus_ia_monthly',
          price: 129.0,
          priceString: '\$129.00',
        ),
        'plus_yearly': _buildStorePackage(
          packageId: 'plus_yearly',
          type: PackageType.annual,
          productId: 'plus_ia_yearly',
          price: 960.0,
          priceString: '\$960.00',
        ),
        'essential': _buildStorePackage(
          packageId: 'essential',
          type: PackageType.monthly,
          productId: 'essential_monthly',
          price: 79.0,
          priceString: '\$79.00',
        ),
        'essential_yearly': _buildStorePackage(
          packageId: 'essential_yearly',
          type: PackageType.annual,
          productId: 'essential_yearly',
          price: 648.0,
          priceString: '\$648.00',
        ),
      };

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PaywallScreen(
            loadStorePackages: () async =>
                StorePackagesResult(packages: packages),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Plus IA'));
      await t.pumpAndSettle();

      expect(find.text('\$129.00'), findsOneWidget);
      expect(find.text('\$79.00'), findsOneWidget);
      expect(find.text('\$119 MXN'), findsNothing);
      expect(find.text('\$69 MXN'), findsNothing);

      await t.tap(find.textContaining('Anual'));
      await t.pumpAndSettle();

      expect(find.text('\$960.00'), findsOneWidget);
      expect(find.text('\$648.00'), findsOneWidget);
      expect(
        find.text(
          'El importe de \$960.00 MXN corresponde al año completo. El equivalente mensual es informativo; no es un cobro mensual.',
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    test('amountForConfirmation evita duplicar código de moneda', () {
      final fromStoreWithCurrency = ResolvedPlanPrice.fromPackageOrFallback(
        'plus_monthly',
        _buildStorePackage(
          packageId: 'plus_monthly',
          type: PackageType.monthly,
          productId: 'plus_ia_monthly',
          price: 119.0,
          priceString: '\$119.00 MXN',
        ),
      );
      expect(fromStoreWithCurrency.amountForConfirmation, '\$119.00');

      final fromStoreWithoutCurrency = ResolvedPlanPrice.fromPackageOrFallback(
        'plus_monthly',
        _buildStorePackage(
          packageId: 'plus_monthly',
          type: PackageType.monthly,
          productId: 'plus_ia_monthly',
          price: 119.0,
          priceString: '\$119.00',
        ),
      );
      expect(fromStoreWithoutCurrency.amountForConfirmation, '\$119.00');
    });

    test('reglas duras: 0 Icons.* y 0 #3B82F6 en archivos nuevos/modificados', () {
      const files = [
        'lib/screens/paywall_screen.dart',
        'lib/screens/subscription_confirmation_screen.dart',
        'lib/models/plan_pricing.dart',
      ];
      final iconsRegex = RegExp(r'\bIcons\.[a-zA-Z0-9_]+');
      for (final path in files) {
        final content = File(path).readAsStringSync();
        expect(iconsRegex.hasMatch(content), isFalse, reason: path);
        expect(
          content.toUpperCase().contains('3B82F6'),
          isFalse,
          reason: path,
        );
      }
    });
  });
}

import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/services/auth_service.dart';
import 'package:coparenting_flutter/services/plan_package_resolver.dart';
import 'package:coparenting_flutter/services/purchases_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Package _buildPackage({
  required String packageId,
  required PackageType type,
  required String productId,
  required double price,
  required String priceString,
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
      'MXN',
    ),
    const PresentedOfferingContext('default', null, null),
  );
}

/// Offering con los 4 IDs reales de RevenueCat y product ids genéricos que no
/// contienen nombre de plan ni periodo.
List<Package> _realIdOfferingWithGenericProducts() => <Package>[
  _buildPackage(
    packageId: r'$rc_monthly',
    type: PackageType.monthly,
    productId: 'sku_gen_a1',
    price: 69.0,
    priceString: '\$69.00',
  ),
  _buildPackage(
    packageId: r'$rc_annual',
    type: PackageType.annual,
    productId: 'sku_gen_a2',
    price: 899.0,
    priceString: '\$899.00',
  ),
  _buildPackage(
    packageId: 'essential_annual',
    type: PackageType.annual,
    productId: 'sku_gen_a3',
    price: 599.0,
    priceString: '\$599.00',
  ),
  _buildPackage(
    packageId: 'plus_monthly',
    type: PackageType.monthly,
    productId: 'sku_gen_a4',
    price: 119.0,
    priceString: '\$119.00',
  ),
];

Map<String, Package> _resolveAll(PurchasesService service, List<Package> offering) {
  const keys = ['essential', 'essential_yearly', 'plus_monthly', 'plus_yearly'];
  final resolved = <String, Package>{};
  for (final key in keys) {
    final match = service.resolvePackageFromOffering(offering, key);
    if (match != null) resolved[key] = match;
  }
  return resolved;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Resolución explícita de paquetes RevenueCat', () {
    test('mapea los 4 planes a los package.identifier reales', () {
      expect(explicitPackageIdForPlan('essential'), r'$rc_monthly');
      expect(explicitPackageIdForPlan('essential_yearly'), 'essential_annual');
      expect(explicitPackageIdForPlan('plus_monthly'), 'plus_monthly');
      expect(explicitPackageIdForPlan('plus_yearly'), r'$rc_annual');
      expect(explicitPackageIdForPlan('desconocido'), isNull);
    });

    test('los 4 IDs reales resuelven plan y periodo aunque el product id sea genérico', () {
      final service = PurchasesService();
      final offering = _realIdOfferingWithGenericProducts();
      final resolved = _resolveAll(service, offering);

      expect(resolved['essential']!.identifier, r'$rc_monthly');
      expect(resolved['essential']!.packageType, PackageType.monthly);
      expect(resolved['essential_yearly']!.identifier, 'essential_annual');
      expect(resolved['essential_yearly']!.packageType, PackageType.annual);
      expect(resolved['plus_monthly']!.identifier, 'plus_monthly');
      expect(resolved['plus_monthly']!.packageType, PackageType.monthly);
      expect(resolved['plus_yearly']!.identifier, r'$rc_annual');
      expect(resolved['plus_yearly']!.packageType, PackageType.annual);
    });

    test('la coincidencia explícita tiene prioridad sobre la heurística', () {
      // Dos paquetes con subcadenas heurísticas de Esencial mensual: el ID
      // explícito $rc_monthly debe ganar aunque aparezca después.
      final offering = <Package>[
        _buildPackage(
          packageId: 'legacy_essential_monthly',
          type: PackageType.monthly,
          productId: 'essential_monthly_old',
          price: 79.0,
          priceString: '\$79.00',
        ),
        _buildPackage(
          packageId: r'$rc_monthly',
          type: PackageType.monthly,
          productId: 'sku_gen_a1',
          price: 69.0,
          priceString: '\$69.00',
        ),
        _buildPackage(
          packageId: 'legacy_plus_yearly',
          type: PackageType.annual,
          productId: 'plus_annual_old',
          price: 999.0,
          priceString: '\$999.00',
        ),
        _buildPackage(
          packageId: r'$rc_annual',
          type: PackageType.annual,
          productId: 'sku_gen_a2',
          price: 899.0,
          priceString: '\$899.00',
        ),
      ];

      expect(
        resolvePlanPackageIndex(
          planKey: 'essential',
          packages: [
            for (final p in offering)
              (
                packageIdentifier: p.identifier,
                productIdentifier: p.storeProduct.identifier,
              ),
          ],
        ),
        1,
      );
      expect(
        resolvePlanPackageIndex(
          planKey: 'plus_yearly',
          packages: [
            for (final p in offering)
              (
                packageIdentifier: p.identifier,
                productIdentifier: p.storeProduct.identifier,
              ),
          ],
        ),
        3,
      );
    });

    test('offering con IDs desconocidos no mezcla Esencial con Plus', () {
      final service = PurchasesService();
      final desconocidos = <Package>[
        _buildPackage(
          packageId: 'paquete_a',
          type: PackageType.monthly,
          productId: 'sku_1',
          price: 10.0,
          priceString: '\$10.00',
        ),
        _buildPackage(
          packageId: 'paquete_b',
          type: PackageType.annual,
          productId: 'sku_2',
          price: 100.0,
          priceString: '\$100.00',
        ),
      ];

      for (final key in [
        'essential',
        'essential_yearly',
        'plus_monthly',
        'plus_yearly',
      ]) {
        expect(
          service.resolvePackageFromOffering(desconocidos, key),
          isNull,
          reason: 'IDs desconocidos no deben asignarse a $key',
        );
      }
    });

    test('heurística de respaldo solo aplica si el ID explícito no está', () {
      final service = PurchasesService();
      final offering = <Package>[
        _buildPackage(
          packageId: 'plan_esencial_mensual',
          type: PackageType.monthly,
          productId: 'suscripcion_essential_monthly',
          price: 69.0,
          priceString: '\$69.00',
        ),
        _buildPackage(
          packageId: 'plan_plus_mensual',
          type: PackageType.monthly,
          productId: 'suscripcion_plus_monthly',
          price: 119.0,
          priceString: '\$119.00',
        ),
      ];

      expect(
        service.resolvePackageFromOffering(offering, 'essential')!.identifier,
        'plan_esencial_mensual',
      );
      expect(
        service.resolvePackageFromOffering(offering, 'plus_monthly')!.identifier,
        'plan_plus_mensual',
      );
      // Sin paquete anual en el offering no se debe reutilizar un mensual.
      expect(service.resolvePackageFromOffering(offering, 'plus_yearly'), isNull);
      expect(
        service.resolvePackageFromOffering(offering, 'essential_yearly'),
        isNull,
      );
    });

    testWidgets(
      'paywall compra el paquete del plan y periodo elegidos',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(412, 2600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        authService.debugSetSession(
          User(id: 'user-test', email: 'test@example.com', displayName: 'Test'),
          'fam-test',
        );
        addTearDown(() => authService.debugSetSession(null, null));

        final offering = _realIdOfferingWithGenericProducts();
        final resolved = _resolveAll(PurchasesService(), offering);
        Package? purchased;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PaywallScreen(
              loadStorePackages: () async =>
                  StorePackagesResult(packages: resolved),
              purchasePackage: (
                package, {
                required familyId,
                required purchaserUserId,
              }) async {
                purchased = package;
                return const PurchaseOutcome(
                  confirmed: false,
                  cancelled: true,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Por defecto Esencial; se elige Plus IA mensual.
        await tester.tap(find.text('Plus IA'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('paywall-fixed-cta')));
        await tester.pumpAndSettle();
        expect(purchased!.identifier, 'plus_monthly');

        // Esencial mensual.
        await tester.tap(find.text('Esencial'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('paywall-fixed-cta')));
        await tester.pumpAndSettle();
        expect(purchased!.identifier, r'$rc_monthly');

        // Esencial anual.
        await tester.tap(find.textContaining('Anual'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('paywall-fixed-cta')));
        await tester.pumpAndSettle();
        expect(purchased!.identifier, 'essential_annual');

        // Plus IA anual.
        await tester.tap(find.text('Plus IA'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('paywall-fixed-cta')));
        await tester.pumpAndSettle();
        expect(purchased!.identifier, r'$rc_annual');
      },
    );
  });
}

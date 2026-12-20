import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../demo/demo_mode.dart';
import '../models/plan_pricing.dart';
import 'plan_package_resolver.dart';

/// Resultado de cargar los paquetes de planes desde RevenueCat.
class StorePackagesResult {
  final Map<String, Package> packages;
  final String? errorMessage;

  const StorePackagesResult({
    required this.packages,
    this.errorMessage,
  });
}

/// Resultado detallado de un intento de compra en RevenueCat.
class PurchaseOutcome {
  final bool confirmed;
  final bool cancelled;
  final String? errorMessage;
  final CustomerInfo? customerInfo;
  final String? managementUrl;
  final DateTime? expirationDate;
  final bool willRenew;

  const PurchaseOutcome({
    required this.confirmed,
    required this.cancelled,
    this.errorMessage,
    this.customerInfo,
    this.managementUrl,
    this.expirationDate,
    this.willRenew = true,
  });
}

/// Estado tras regresar de la gestión de suscripción en Google Play.
enum ManageReturnOutcome { cancelledConfirmed, unchanged, unverified }

/// Resultado de verificar el estado real de la suscripción en RevenueCat.
class SubscriptionVerificationResult {
  final ManageReturnOutcome outcome;
  final DateTime? accessEndsAt;
  final String? managementUrl;
  final String? errorMessage;

  const SubscriptionVerificationResult({
    required this.outcome,
    this.accessEndsAt,
    this.managementUrl,
    this.errorMessage,
  });
}

class PurchasesService {
  static const String _androidApiKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
    defaultValue: 'goog_KwJRgTDUVwHfPxbGTQFpDpGhcoB',
  );
  static const String _iosApiKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
  static const String _entitlementId = 'essential_access';

  static String get _apiKey {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosApiKey;
    }
    return _androidApiKey;
  }

  bool _initialized = false;
  String? _activeUserId;

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<void> init(String userId, {String? familyId}) async {
    // Demo: nunca inicializar RevenueCat ni asociar una identidad ficticia.
    if (DemoMode.instance.active) return;
    final key = _apiKey;
    if (key.isEmpty) {
      debugPrint(
        '[Purchases] Clave de RevenueCat no definida para ${defaultTargetPlatform.name}; SDK no inicializado. '
        'Pasa --dart-define=REVENUECAT_ANDROID_KEY=... o --dart-define=REVENUECAT_IOS_KEY=...',
      );
      return;
    }

    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);

      final revenueCatUserId = familyId ?? userId;
      if (!_initialized) {
        final configuration = PurchasesConfiguration(key)
          ..appUserID = revenueCatUserId;
        await Purchases.configure(configuration);
        _initialized = true;
        _activeUserId = revenueCatUserId;
        debugPrint(
          '[Purchases] SDK inicializado para la identidad activa (${defaultTargetPlatform.name})',
        );
        if (familyId != null) {
          await Purchases.setAttributes({'coparenting_family_id': familyId});
        }
        return;
      }

      if (_activeUserId != revenueCatUserId) {
        await Purchases.logIn(revenueCatUserId);
        _activeUserId = revenueCatUserId;
      }

      if (familyId != null) {
        await Purchases.setAttributes({'coparenting_family_id': familyId});
      }
    } catch (e) {
      debugPrint('[Purchases] Error al inicializar/cambiar usuario: $e');
    }
  }

  Future<void> setFamilyContext({
    required String userId,
    String? familyId,
  }) async {
    if (DemoMode.instance.active) return;
    if (!isConfigured) {
      debugPrint('[Purchases] RevenueCat no está configurado, omitiendo setFamilyContext.');
      return;
    }
    await init(userId, familyId: familyId);
    final expectedUserId = familyId ?? userId;
    if (!_initialized || _activeUserId != expectedUserId) {
      throw StateError(
        'No se pudo preparar la identidad familiar de RevenueCat.',
      );
    }
  }

  Future<void> signOut() async {
    if (DemoMode.instance.active) return;
    if (!_initialized) {
      _activeUserId = null;
      return;
    }

    try {
      await Purchases.logOut();
    } catch (e) {
      debugPrint('[Purchases] Error al cerrar sesión: $e');
    } finally {
      _activeUserId = null;
    }
  }

  static const String _essentialEntitlementId = 'essential_access';
  static const String _aiEntitlementId = 'ai_access';

  Future<Offering?> getActiveOffering() async {
    if (DemoMode.instance.active) return null;
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current;
    } catch (e) {
      debugPrint('[Purchases] Error al obtener offerings: $e');
      return null;
    }
  }

  static const List<String> _allPlanKeys = [
    'essential',
    'essential_yearly',
    'plus_monthly',
    'plus_yearly',
  ];

  /// Resuelve el paquete del offering para [planKey]: primero por
  /// `package.identifier` explícito y después por heurística de subcadenas.
  /// Expuesto para pruebas; no forma parte del flujo público de la app.
  @visibleForTesting
  Package? resolvePackageFromOffering(List<Package> packages, String planKey) {
    final index = resolvePlanPackageIndex(
      planKey: planKey,
      packages: [
        for (final package in packages)
          (
            packageIdentifier: package.identifier,
            productIdentifier: package.storeProduct.identifier,
          ),
      ],
    );
    return index == null ? null : packages[index];
  }

  Package? _resolvePackageFromPackages(List<Package> packages, String planKey) =>
      resolvePackageFromOffering(packages, planKey);

  /// Carga los paquetes disponibles del offering activo indexados por clave de plan.
  Future<StorePackagesResult> loadPlanPackages() async {
    if (DemoMode.instance.active) {
      return const StorePackagesResult(
        packages: {},
        errorMessage: 'Modo demo: crea tu cuenta para suscribirte',
      );
    }
    if (!isConfigured) {
      return const StorePackagesResult(
        packages: {},
        errorMessage: 'RevenueCat no configurado',
      );
    }

    try {
      final offerings = await Purchases.getOfferings();
      final offering = offerings.current;
      if (offering == null) {
        return const StorePackagesResult(
          packages: {},
          errorMessage: 'No se encontró un offering activo en RevenueCat',
        );
      }
      final packages = offering.availablePackages;
      final resolved = <String, Package>{};
      for (final key in _allPlanKeys) {
        final match = _resolvePackageFromPackages(packages, key);
        if (match != null) {
          resolved[key] = match;
        }
      }
      return StorePackagesResult(packages: resolved);
    } catch (e) {
      debugPrint('[Purchases] Error al cargar precios de tienda: $e');
      return StorePackagesResult(
        packages: const {},
        errorMessage: e.toString(),
      );
    }
  }

  /// Carga los precios resueltos desde tienda con fallback automático por plan.
  Future<Map<String, ResolvedPlanPrice>> loadResolvedPlanPrices() async {
    final result = await loadPlanPackages();
    return {
      for (final key in _allPlanKeys)
        key: ResolvedPlanPrice.fromPackageOrFallback(key, result.packages[key]),
    };
  }

  Future<Package?> getPackageForPlan({
    required String planKey, // 'essential', 'plus_monthly', 'plus_yearly'
  }) async {
    final offering = await getActiveOffering();
    if (offering == null) return null;
    return _resolvePackageFromPackages(offering.availablePackages, planKey);
  }

  Future<Package?> getEssentialPackage() async {
    return getPackageForPlan(planKey: 'essential');
  }

  /// Ejecuta la compra en RevenueCat y devuelve el detalle real confirmado.
  Future<PurchaseOutcome> purchasePackageWithResult(
    Package package, {
    required String familyId,
    required String purchaserUserId,
  }) async {
    if (DemoMode.instance.active) {
      final blocked = DemoMode.instance.block('purchase');
      return PurchaseOutcome(
        confirmed: false,
        cancelled: false,
        errorMessage: blocked.toString(),
      );
    }
    try {
      await setFamilyContext(userId: purchaserUserId, familyId: familyId);
      await Purchases.setAttributes({
        'coparenting_family_id': familyId,
        'coparenting_purchaser_uid': purchaserUserId,
      });
      final purchaseResult = await Purchases.purchase(
        PurchaseParams.package(package),
      );
      final info = purchaseResult.customerInfo;
      final active = info.entitlements.active;
      final entitlement =
          active[_aiEntitlementId] ??
          active[_essentialEntitlementId] ??
          active[_entitlementId];
      final hasAccess = entitlement != null && entitlement.isActive;
      debugPrint('[Purchases] Compra completada. Acceso: $hasAccess');
      if (!hasAccess) {
        return PurchaseOutcome(
          confirmed: false,
          cancelled: false,
          customerInfo: info,
          managementUrl: info.managementURL,
          errorMessage: 'RevenueCat aún no confirmó un entitlement activo.',
        );
      }
      final rawExp = entitlement.expirationDate ?? info.latestExpirationDate;
      return PurchaseOutcome(
        confirmed: true,
        cancelled: false,
        customerInfo: info,
        managementUrl: info.managementURL,
        expirationDate: rawExp != null ? DateTime.tryParse(rawExp) : null,
        willRenew: entitlement.willRenew,
      );
    } on PurchasesError catch (e) {
      if (e.code == PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('[Purchases] Compra cancelada por el usuario.');
        return const PurchaseOutcome(confirmed: false, cancelled: true);
      }
      debugPrint('[Purchases] Error en compra: ${e.code} - ${e.message}');
      return PurchaseOutcome(
        confirmed: false,
        cancelled: false,
        errorMessage: '${e.code.name}: ${e.message}',
      );
    } catch (e) {
      debugPrint('[Purchases] Error inesperado en compra: $e');
      return PurchaseOutcome(
        confirmed: false,
        cancelled: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> purchasePackage(
    Package package, {
    required String familyId,
    required String purchaserUserId,
  }) async {
    final outcome = await purchasePackageWithResult(
      package,
      familyId: familyId,
      purchaserUserId: purchaserUserId,
    );
    return outcome.confirmed;
  }

  Future<bool> restorePurchases() async {
    if (DemoMode.instance.active) {
      DemoMode.instance.block('restore-purchases');
      return false;
    }
    try {
      final customerInfo = await Purchases.restorePurchases();
      final active = customerInfo.entitlements.active;
      final hasAccess =
          active.containsKey(_essentialEntitlementId) ||
          active.containsKey(_aiEntitlementId);
      debugPrint('[Purchases] Restauración completada. Acceso: $hasAccess');
      return hasAccess;
    } catch (e) {
      debugPrint('[Purchases] Error al restaurar: $e');
      return false;
    }
  }

  /// Registra eventos de interacción con el paywall en atributos de RevenueCat.
  /// Eventos: 'shown', 'dismissed', 'purchase_attempt'.
  Future<void> logPaywallEvent(String event, {String? plan}) async {
    if (DemoMode.instance.active) return;
    if (!_initialized) return;
    try {
      await Purchases.setAttributes({
        'paywall_last_event': event,
        'paywall_last_event_ts': DateTime.now().toUtc().toIso8601String(),
        if (plan != null) 'paywall_last_plan': plan, // ignore: use_null_aware_elements
      });
      debugPrint('[Purchases] Paywall: $event${plan != null ? " | plan=$plan" : ""}');
    } catch (e) {
      debugPrint('[Purchases] Error logging paywall event: $e');
    }
  }

  Future<bool> checkCurrentAccess() async {
    if (DemoMode.instance.active) return false;
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      final active = customerInfo.entitlements.active;
      return active.containsKey(_essentialEntitlementId) ||
          active.containsKey(_aiEntitlementId);
    } catch (e) {
      debugPrint('[Purchases] Error al verificar acceso: $e');
      return false;
    }
  }

  /// Consulta fresca en RevenueCat tras volver desde la gestión en Google Play.
  Future<SubscriptionVerificationResult>
      verifySubscriptionAfterManagement() async {
    if (DemoMode.instance.active) {
      return const SubscriptionVerificationResult(
        outcome: ManageReturnOutcome.unverified,
        errorMessage: 'Modo demo: crea tu cuenta para gestionar tu suscripción',
      );
    }
    if (!isConfigured || !_initialized) {
      return const SubscriptionVerificationResult(
        outcome: ManageReturnOutcome.unverified,
        errorMessage: 'RevenueCat no inicializado',
      );
    }
    try {
      await Purchases.invalidateCustomerInfoCache();
      final info = await Purchases.getCustomerInfo();
      final activeEnt =
          info.entitlements.active[_aiEntitlementId] ??
          info.entitlements.active[_essentialEntitlementId] ??
          info.entitlements.active[_entitlementId];
      final anyEnt =
          activeEnt ??
          info.entitlements.all[_aiEntitlementId] ??
          info.entitlements.all[_essentialEntitlementId] ??
          info.entitlements.all[_entitlementId];

      if (anyEnt == null) {
        return SubscriptionVerificationResult(
          outcome: ManageReturnOutcome.unverified,
          managementUrl: info.managementURL,
          errorMessage: 'No se encontró suscripción en RevenueCat',
        );
      }

      if (anyEnt.unsubscribeDetectedAt != null ||
          (anyEnt.isActive && !anyEnt.willRenew)) {
        final rawDate = anyEnt.expirationDate ?? info.latestExpirationDate;
        final parsedDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
        if (parsedDate != null) {
          return SubscriptionVerificationResult(
            outcome: ManageReturnOutcome.cancelledConfirmed,
            accessEndsAt: parsedDate,
            managementUrl: info.managementURL,
          );
        }
        return SubscriptionVerificationResult(
          outcome: ManageReturnOutcome.unverified,
          managementUrl: info.managementURL,
          errorMessage: 'RevenueCat no devolvió fecha de fin de acceso',
        );
      }

      if (anyEnt.isActive && anyEnt.willRenew) {
        return SubscriptionVerificationResult(
          outcome: ManageReturnOutcome.unchanged,
          managementUrl: info.managementURL,
        );
      }

      return SubscriptionVerificationResult(
        outcome: ManageReturnOutcome.unverified,
        managementUrl: info.managementURL,
      );
    } catch (e) {
      debugPrint('[Purchases] Error al verificar tras gestión: $e');
      return SubscriptionVerificationResult(
        outcome: ManageReturnOutcome.unverified,
        errorMessage: e.toString(),
      );
    }
  }

  /// Construye la URI oficial para gestionar la suscripción en Google Play.
  Uri buildGooglePlayManagementUri({
    String? managementUrl,
    String? productId,
  }) {
    if (managementUrl != null && managementUrl.trim().isNotEmpty) {
      final parsed = Uri.tryParse(managementUrl.trim());
      if (parsed != null &&
          (parsed.scheme == 'https' || parsed.scheme == 'http')) {
        return parsed;
      }
    }
    return Uri.https(
      'play.google.com',
      '/store/account/subscriptions',
      {
        'package': 'com.coparentingmx.app',
        if (productId != null && productId.isNotEmpty) 'sku': productId,
      },
    );
  }
}

final purchasesService = PurchasesService();

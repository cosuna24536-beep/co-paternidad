import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PurchasesService {
  static const String _androidApiKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
  );
  static const String _iosApiKey = String.fromEnvironment(
    'REVENUECAT_IOS_KEY',
  );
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

  Future<void> init(String userId) async {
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

      if (!_initialized) {
        final configuration = PurchasesConfiguration(key)
          ..appUserID = userId;
        await Purchases.configure(configuration);
        _initialized = true;
        _activeUserId = userId;
        debugPrint('[Purchases] SDK inicializado para user: $userId (${defaultTargetPlatform.name})');
        return;
      }

      if (_activeUserId == userId) {
        return;
      }

      await Purchases.logIn(userId);
      _activeUserId = userId;
      debugPrint('[Purchases] SDK reasignado a user: $userId');
    } catch (e) {
      debugPrint('[Purchases] Error al inicializar/cambiar usuario: $e');
    }
  }

  Future<void> signOut() async {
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
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current;
    } catch (e) {
      debugPrint('[Purchases] Error al obtener offerings: $e');
      return null;
    }
  }

  Future<Package?> getPackageForPlan({
    required String planKey, // 'essential', 'plus_monthly', 'plus_yearly'
  }) async {
    final offering = await getActiveOffering();
    if (offering == null) return null;

    if (planKey == 'plus_yearly') {
      if (offering.annual != null) return offering.annual;
      for (final p in offering.availablePackages) {
        if (p.identifier.contains('year') || p.storeProduct.identifier.contains('year')) {
          return p;
        }
      }
    }

    if (planKey == 'plus_monthly') {
      for (final p in offering.availablePackages) {
        if (p.identifier.contains('plus') || p.storeProduct.identifier.contains('plus')) {
          return p;
        }
      }
    }

    // Default o essential
    for (final p in offering.availablePackages) {
      if (p.identifier.contains('essential') || p.storeProduct.identifier.contains('essential')) {
        return p;
      }
    }

    return offering.monthly ?? offering.availablePackages.firstOrNull;
  }

  Future<Package?> getEssentialPackage() async {
    return getPackageForPlan(planKey: 'essential');
  }

  Future<bool> purchasePackage(Package package) async {
    try {
      final purchaseResult = await Purchases.purchase(
        PurchaseParams.package(package),
      );
      final active = purchaseResult.customerInfo.entitlements.active;
      final hasAccess = active.containsKey(_essentialEntitlementId) ||
          active.containsKey(_aiEntitlementId) ||
          active.containsKey(_entitlementId);
      debugPrint('[Purchases] Compra completada. Acceso: $hasAccess');
      return hasAccess;
    } on PurchasesError catch (e) {
      if (e.code == PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('[Purchases] Compra cancelada por el usuario.');
        return false;
      }
      debugPrint('[Purchases] Error en compra: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('[Purchases] Error inesperado en compra: $e');
      return false;
    }
  }

  Future<bool> restorePurchases() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      final hasAccess = customerInfo.entitlements.active.containsKey(
        _entitlementId,
      );
      debugPrint('[Purchases] Restauración completada. Acceso: $hasAccess');
      return hasAccess;
    } catch (e) {
      debugPrint('[Purchases] Error al restaurar: $e');
      return false;
    }
  }

  Future<bool> checkCurrentAccess() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.active.containsKey(_entitlementId);
    } catch (e) {
      debugPrint('[Purchases] Error al verificar acceso: $e');
      return false;
    }
  }
}

final purchasesService = PurchasesService();

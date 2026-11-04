import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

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

    final packages = offering.availablePackages;
    bool isPlus(Package package) {
      final id = '${package.identifier} ${package.storeProduct.identifier}'
          .toLowerCase();
      return id.contains('plus');
    }

    bool isYearly(Package package) {
      final id = '${package.identifier} ${package.storeProduct.identifier}'
          .toLowerCase();
      return id.contains('year') || id.contains('annual') || id.contains('p1y');
    }

    bool isMonthly(Package package) {
      final id = '${package.identifier} ${package.storeProduct.identifier}'
          .toLowerCase();
      return id.contains('month') ||
          id.contains('monthly') ||
          id.contains('p1m');
    }

    bool isEssential(Package package) {
      final id = '${package.identifier} ${package.storeProduct.identifier}'
          .toLowerCase();
      return id.contains('essential');
    }

    if (planKey == 'essential_yearly') {
      return packages.where(isEssential).where(isYearly).firstOrNull;
    }
    if (planKey == 'plus_yearly') {
      return packages.where(isPlus).where(isYearly).firstOrNull;
    }
    if (planKey == 'plus_monthly') {
      return packages.where(isPlus).where(isMonthly).firstOrNull;
    }
    return packages
        .where((p) {
          final id = '${p.identifier} ${p.storeProduct.identifier}'
              .toLowerCase();
          return id.contains('essential');
        })
        .where(isMonthly)
        .firstOrNull;
  }

  Future<Package?> getEssentialPackage() async {
    return getPackageForPlan(planKey: 'essential');
  }

  Future<bool> purchasePackage(
    Package package, {
    required String familyId,
    required String purchaserUserId,
  }) async {
    try {
      await setFamilyContext(userId: purchaserUserId, familyId: familyId);
      await Purchases.setAttributes({
        'coparenting_family_id': familyId,
        'coparenting_purchaser_uid': purchaserUserId,
      });
      final purchaseResult = await Purchases.purchase(
        PurchaseParams.package(package),
      );
      final active = purchaseResult.customerInfo.entitlements.active;
      final hasAccess =
          active.containsKey(_essentialEntitlementId) ||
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
}

final purchasesService = PurchasesService();

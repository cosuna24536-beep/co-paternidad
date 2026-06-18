import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PurchasesService {
  static const String _androidApiKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
  );
  static const String _entitlementId = 'essential_access';

  bool _initialized = false;
  String? _activeUserId;

  bool get isConfigured => _androidApiKey.isNotEmpty;

  Future<void> init(String userId) async {
    if (_androidApiKey.isEmpty) {
      debugPrint(
        '[Purchases] REVENUECAT_ANDROID_KEY no definida; SDK no inicializado. '
        'Pasa --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx',
      );
      return;
    }

    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);

      if (!_initialized) {
        final configuration = PurchasesConfiguration(_androidApiKey)
          ..appUserID = userId;
        await Purchases.configure(configuration);
        _initialized = true;
        _activeUserId = userId;
        debugPrint('[Purchases] SDK inicializado para user: $userId');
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

  Future<Offering?> getActiveOffering() async {
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current;
    } catch (e) {
      debugPrint('[Purchases] Error al obtener offerings: $e');
      return null;
    }
  }

  Future<Package?> getEssentialPackage() async {
    final offering = await getActiveOffering();
    if (offering == null) return null;
    return offering.monthly ?? offering.availablePackages.firstOrNull;
  }

  Future<bool> purchasePackage(Package package) async {
    try {
      final customerInfo = await Purchases.purchasePackage(package);
      final hasAccess = customerInfo.entitlements.active.containsKey(
        _entitlementId,
      );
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

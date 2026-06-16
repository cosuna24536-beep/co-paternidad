import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Servicio que encapsula la lógica de RevenueCat.
///
/// ⚠️  CONFIGURACIÓN REQUERIDA:
/// Reemplaza [_androidApiKey] con tu Public SDK Key de RevenueCat
/// (Dashboard → Project Settings → API Keys → Android).
///
/// Product configurado: [_entitlementId] = 'essential'
/// Oferta configurada:  product ID 'essential_monthly' en Play Console.
class PurchasesService {
  // ── Constantes de configuración ─────────────────────────────────────────────
  /// Public SDK Key de Android de RevenueCat.
  /// Pásala en build/run sin hardcodearla:
  ///   flutter run --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx
  /// (Para Test Store usa la public key del app "Test Store" del dashboard.)
  static const String _androidApiKey =
      String.fromEnvironment('REVENUECAT_ANDROID_KEY');

  /// ID del entitlement configurado en el dashboard de RevenueCat.
  /// DEBE coincidir con el backend (normalizeEntitlements / gate de acceso
  /// en api/src/server.ts usan 'essential_access').
  static const String _entitlementId = 'essential_access';

  // ── Estado interno ───────────────────────────────────────────────────────────
  bool _initialized = false;

  /// Inicializa RevenueCat con el userId del usuario autenticado.
  /// Llama esto justo después de autenticar al usuario.
  Future<void> init(String userId) async {
    if (_initialized) return;
    if (_androidApiKey.isEmpty) {
      debugPrint(
        '[Purchases] REVENUECAT_ANDROID_KEY no definida; SDK no inicializado. '
        'Pasa --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx',
      );
      return;
    }
    try {
      await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.error,
      );
      final configuration = PurchasesConfiguration(_androidApiKey)
        ..appUserID = userId;
      await Purchases.configure(configuration);
      _initialized = true;
      debugPrint('[Purchases] SDK inicializado para user: $userId');
    } catch (e) {
      debugPrint('[Purchases] Error al inicializar: $e');
    }
  }

  /// Obtiene la oferta activa de RevenueCat.
  /// Retorna `null` si no hay ofertas disponibles o hubo un error.
  Future<Offering?> getActiveOffering() async {
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current;
    } catch (e) {
      debugPrint('[Purchases] Error al obtener offerings: $e');
      return null;
    }
  }

  /// Obtiene el primer paquete de la oferta activa (ej. mensual).
  /// Retorna `null` si no hay paquetes disponibles.
  Future<Package?> getEssentialPackage() async {
    final offering = await getActiveOffering();
    if (offering == null) return null;

    // Buscar el paquete mensual, o el primero disponible como fallback
    return offering.monthly ??
        offering.availablePackages.firstOrNull;
  }

  /// Ejecuta la compra de un paquete específico.
  ///
  /// Retorna `true` si el usuario tiene acceso al entitlement [_entitlementId]
  /// tras la compra (compra exitosa o ya tenía acceso).
  /// Retorna `false` si el usuario canceló o hubo un error.
  Future<bool> purchasePackage(Package package) async {
    try {
      final customerInfo = await Purchases.purchasePackage(package);
      final hasAccess = customerInfo
          .entitlements
          .active
          .containsKey(_entitlementId);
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

  /// Restaura compras previas del usuario.
  ///
  /// Retorna `true` si el usuario tiene acceso al entitlement tras restaurar.
  Future<bool> restorePurchases() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      final hasAccess = customerInfo
          .entitlements
          .active
          .containsKey(_entitlementId);
      debugPrint('[Purchases] Restauración completada. Acceso: $hasAccess');
      return hasAccess;
    } catch (e) {
      debugPrint('[Purchases] Error al restaurar: $e');
      return false;
    }
  }

  /// Verifica si el usuario actual ya tiene el entitlement activo en RevenueCat.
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

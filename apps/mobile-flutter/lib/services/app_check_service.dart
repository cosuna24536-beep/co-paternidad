import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Configuración de proveedores de Firebase App Check según plataforma y modo.
///
/// Fase actual: **solo monitoreo**. App Check genera y envía tokens, pero no hay
/// enforcement en Firebase Console ni en el backend, por lo que ningún usuario
/// real puede quedar bloqueado si la verificación falla.
@immutable
class AppCheckProviderConfig {
  const AppCheckProviderConfig({
    required this.platform,
    required this.isWeb,
    required this.isDebug,
  });

  /// Detecta la configuración del entorno de ejecución actual.
  factory AppCheckProviderConfig.current() => AppCheckProviderConfig(
        platform: defaultTargetPlatform,
        isWeb: kIsWeb,
        isDebug: kDebugMode,
      );

  final TargetPlatform platform;
  final bool isWeb;
  final bool isDebug;

  bool get isAndroid => !isWeb && platform == TargetPlatform.android;

  bool get isApple =>
      !isWeb &&
      (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);

  /// Web y escritorio quedan fuera hasta registrar un proveedor válido
  /// (reCAPTCHA en web; el escritorio solo admite el proveedor debug con token).
  bool get supported => isAndroid || isApple;

  /// Android: Play Integrity en release; proveedor debug solo en builds debug.
  AndroidAppCheckProvider? get androidProvider {
    if (!isAndroid) return null;
    return isDebug
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider();
  }

  /// Apple: App Attest con respaldo DeviceCheck en release; debug solo en debug.
  AppleAppCheckProvider? get appleProvider {
    if (!isApple) return null;
    return isDebug
        ? const AppleDebugProvider()
        : const AppleAppAttestWithDeviceCheckFallbackProvider();
  }
}

/// Firma mínima de activación para poder sustituirla en pruebas sin Firebase real.
typedef AppCheckActivator = Future<void> Function({
  required AndroidAppCheckProvider providerAndroid,
  required AppleAppCheckProvider providerApple,
});

/// Tiempo máximo que el arranque espera la activación antes de continuar.
const Duration defaultAppCheckTimeout = Duration(seconds: 5);

/// Activa Firebase App Check en modo monitoreo sin bloquear el arranque.
///
/// Devuelve `true` solo si la activación terminó a tiempo. Cualquier error o
/// expiración se registra de forma discreta (sin claves ni tokens) y la app
/// sigue su curso normal.
Future<bool> activateAppCheck({
  AppCheckProviderConfig? config,
  AppCheckActivator? activator,
  Duration timeout = defaultAppCheckTimeout,
}) async {
  final cfg = config ?? AppCheckProviderConfig.current();

  if (!cfg.supported) {
    debugPrint(
      '[AppCheck] Omitido: plataforma sin proveedor configurado (web/escritorio).',
    );
    return false;
  }

  final androidProvider =
      cfg.androidProvider ?? const AndroidPlayIntegrityProvider();
  final appleProvider = cfg.appleProvider ?? const AppleDeviceCheckProvider();
  final activate = activator ?? _activateWithFirebaseAppCheck;

  try {
    await activate(
      providerAndroid: androidProvider,
      providerApple: appleProvider,
    ).timeout(timeout);
    debugPrint(
      '[AppCheck] Activo en modo ${cfg.isDebug ? 'debug' : 'release'} '
      '(${cfg.platform.name}); monitoreo sin enforcement.',
    );
    return true;
  } catch (error) {
    debugPrint(
      '[AppCheck] No se pudo activar (${_describeFailure(error)}); '
      'la app continúa.',
    );
    return false;
  }
}

Future<void> _activateWithFirebaseAppCheck({
  required AndroidAppCheckProvider providerAndroid,
  required AppleAppCheckProvider providerApple,
}) {
  return FirebaseAppCheck.instance.activate(
    providerAndroid: providerAndroid,
    providerApple: providerApple,
  );
}

/// Describe el fallo con tipo y código; nunca incluye tokens ni claves.
String _describeFailure(Object error) {
  if (error is FirebaseException) {
    return 'FirebaseException: ${error.code}';
  }
  return error.runtimeType.toString();
}

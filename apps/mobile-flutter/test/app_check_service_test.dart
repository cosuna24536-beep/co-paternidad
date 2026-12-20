import 'dart:async';
import 'dart:io';

import 'package:coparenting_flutter/services/app_check_service.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const androidDebug = AppCheckProviderConfig(
    platform: TargetPlatform.android,
    isWeb: false,
    isDebug: true,
  );
  const androidRelease = AppCheckProviderConfig(
    platform: TargetPlatform.android,
    isWeb: false,
    isDebug: false,
  );
  const iosDebug = AppCheckProviderConfig(
    platform: TargetPlatform.iOS,
    isWeb: false,
    isDebug: true,
  );
  const iosRelease = AppCheckProviderConfig(
    platform: TargetPlatform.iOS,
    isWeb: false,
    isDebug: false,
  );
  const macosRelease = AppCheckProviderConfig(
    platform: TargetPlatform.macOS,
    isWeb: false,
    isDebug: false,
  );
  const webConfig = AppCheckProviderConfig(
    platform: TargetPlatform.android,
    isWeb: true,
    isDebug: false,
  );
  const desktopConfig = AppCheckProviderConfig(
    platform: TargetPlatform.windows,
    isWeb: false,
    isDebug: false,
  );

  group('AppCheckProviderConfig — selección de proveedor', () {
    test('Android usa Play Integrity en release y debug solo en debug', () {
      expect(androidRelease.supported, isTrue);
      expect(androidRelease.androidProvider, isA<AndroidPlayIntegrityProvider>());
      expect(androidRelease.appleProvider, isNull);

      expect(androidDebug.supported, isTrue);
      expect(androidDebug.androidProvider, isA<AndroidDebugProvider>());
      expect(androidDebug.appleProvider, isNull);
    });

    test('iOS usa App Attest con respaldo DeviceCheck en release', () {
      expect(iosRelease.supported, isTrue);
      expect(
        iosRelease.appleProvider,
        isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
      );
      expect(iosRelease.androidProvider, isNull);
    });

    test('iOS debug usa el proveedor debug y macOS comparte la regla Apple', () {
      expect(iosDebug.appleProvider, isA<AppleDebugProvider>());
      expect(
        macosRelease.appleProvider,
        isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
      );
    });

    test('Web y escritorio quedan fuera mientras no haya proveedor configurado', () {
      expect(webConfig.supported, isFalse);
      expect(webConfig.androidProvider, isNull);
      expect(webConfig.appleProvider, isNull);

      expect(desktopConfig.supported, isFalse);
      expect(desktopConfig.androidProvider, isNull);
      expect(desktopConfig.appleProvider, isNull);
    });
  });

  group('activateAppCheck — activación tolerante a fallos', () {
    test('propaga el proveedor esperado y devuelve true cuando activa', () async {
      AndroidAppCheckProvider? sentAndroid;
      AppleAppCheckProvider? sentApple;

      final ok = await activateAppCheck(
        config: iosRelease,
        activator: ({
          required AndroidAppCheckProvider providerAndroid,
          required AppleAppCheckProvider providerApple,
        }) async {
          sentAndroid = providerAndroid;
          sentApple = providerApple;
        },
      );

      expect(ok, isTrue);
      expect(
        sentApple,
        isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
      );
      // En iOS el proveedor Android no aplica; se envía un valor por defecto.
      expect(sentAndroid, isA<AndroidPlayIntegrityProvider>());
    });

    test('un error al activar no se propaga y la app continúa', () async {
      var calls = 0;

      final ok = await activateAppCheck(
        config: androidRelease,
        activator: ({
          required AndroidAppCheckProvider providerAndroid,
          required AppleAppCheckProvider providerApple,
        }) async {
          calls++;
          throw FirebaseException(
            plugin: 'plugins.flutter.io/firebase_app_check',
            code: 'app-check/network-error',
            message: 'fallo simulado',
          );
        },
      );

      expect(calls, 1);
      expect(ok, isFalse);
    });

    test('una activación que excede el timeout no bloquea el arranque', () async {
      final pending = Completer<void>();

      final ok = await activateAppCheck(
        config: androidDebug,
        timeout: const Duration(milliseconds: 30),
        activator: ({
          required AndroidAppCheckProvider providerAndroid,
          required AppleAppCheckProvider providerApple,
        }) =>
            pending.future,
      );

      expect(ok, isFalse);
      pending.complete();
    });

    test('en web/escritorio no se llama al activador', () async {
      var calls = 0;

      final webOk = await activateAppCheck(
        config: webConfig,
        activator: ({
          required AndroidAppCheckProvider providerAndroid,
          required AppleAppCheckProvider providerApple,
        }) async {
          calls++;
        },
      );
      final desktopOk = await activateAppCheck(
        config: desktopConfig,
        activator: ({
          required AndroidAppCheckProvider providerAndroid,
          required AppleAppCheckProvider providerApple,
        }) async {
          calls++;
        },
      );

      expect(webOk, isFalse);
      expect(desktopOk, isFalse);
      expect(calls, 0);
    });

    test('sin Firebase inicializado devuelve false sin lanzar excepción', () async {
      // Fuerza la ruta real del SDK (sin activador inyectado): Firebase.app()
      // lanza "no-app" y el servicio debe absorberlo.
      final ok = await activateAppCheck(config: androidRelease);
      expect(ok, isFalse);
    });
  });

  group('Guardas de código', () {
    test('main.dart usa el servicio aislado y no activa App Check a mano', () {
      final mainSource = File('lib/main.dart').readAsStringSync();
      expect(mainSource.contains('await activateAppCheck();'), isTrue);
      expect(mainSource.contains('FirebaseAppCheck.instance.activate'), isFalse);
    });

    test('el servicio no hardcodea tokens ni site keys de web', () {
      final serviceSource =
          File('lib/services/app_check_service.dart').readAsStringSync();
      expect(serviceSource.contains('debugToken'), isFalse);
      expect(serviceSource.contains('providerWeb'), isFalse);
      expect(serviceSource.contains('siteKey'), isFalse);
      expect(serviceSource.contains('ReCaptcha'), isFalse);
    });
  });
}

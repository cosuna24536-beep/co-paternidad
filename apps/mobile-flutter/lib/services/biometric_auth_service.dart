import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthService {
  static final BiometricAuthService _instance = BiometricAuthService._internal();
  factory BiometricAuthService() => _instance;
  BiometricAuthService._internal();

  final LocalAuthentication _auth = LocalAuthentication();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static const _keyBiometricEnabled = 'coparentingmx.security.biometric_enabled';
  static const _keyPinHash = 'coparentingmx.security.pin_hash';
  static const _keyRememberEmail = 'coparentingmx.security.remember_email';
  static const _keyDeviceId = 'coparentingmx.security.device_id';

  /// Comprueba si el hardware y el sistema operativo tienen biometría configurada
  Future<bool> canCheckBiometrics() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!isSupported || !canCheck) return false;

      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } on PlatformException catch (e) {
      debugPrint('[Biometrics] Error verificando soporte: $e');
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Autentica con el diálogo nativo biométrico
  Future<bool> authenticateBiometric({String reason = 'Confirma tu huella o rostro para ingresar a CoParenting MX'}) async {
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
          useErrorDialogs: true,
        ),
      );
      return authenticated;
    } on PlatformException catch (e) {
      debugPrint('[Biometrics] Error durante autenticación: $e');
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Preferencia de si la biometría está activada por el usuario
  Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: _keyBiometricEnabled);
    return val == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      await _storage.write(key: _keyBiometricEnabled, value: 'true');
    } else {
      await _storage.delete(key: _keyBiometricEnabled);
    }
  }

  // ── GESTIÓN DE PIN DE 4 DÍGITOS (FALLBACK) ──

  Future<bool> hasPinConfigured() async {
    final hash = await _storage.read(key: _keyPinHash);
    return hash != null && hash.isNotEmpty;
  }

  Future<bool> hasConfiguredPin() => hasPinConfigured();

  Future<void> setPin(String pin) async {
    if (pin.length != 4) throw ArgumentError('El PIN debe ser de 4 números.');
    final hash = _hashPin(pin);
    await _storage.write(key: _keyPinHash, value: hash);
  }

  Future<bool> verifyPin(String pin) async {
    final savedHash = await _storage.read(key: _keyPinHash);
    if (savedHash == null) return false;
    return savedHash == _hashPin(pin);
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _keyPinHash);
  }

  String _hashPin(String pin) {
    // Hash con salt interna fija para CoParenting MX
    final bytes = utf8.encode('coparentingmx_pin_salt_$pin');
    return sha256.convert(bytes).toString();
  }

  // ── RECORDAR CORREO ──

  Future<String?> getRememberedEmail() async {
    return await _storage.read(key: _keyRememberEmail);
  }

  Future<void> saveRememberedEmail(String? email) async {
    if (email != null && email.trim().isNotEmpty) {
      await _storage.write(key: _keyRememberEmail, value: email.trim().toLowerCase());
    } else {
      await _storage.delete(key: _keyRememberEmail);
    }
  }

  // ── IDENTIFICADOR ÚNICO Y MODELO DEL DISPOSITIVO ──

  Future<String> getOrCreateDeviceId() async {
    var id = await _storage.read(key: _keyDeviceId);
    if (id == null || id.isEmpty) {
      id = 'dev_${DateTime.now().millisecondsSinceEpoch}_${(1000 + (DateTime.now().microsecond % 9000))}';
      await _storage.write(key: _keyDeviceId, value: id);
    }
    return id;
  }

  String getDeviceModelName() {
    if (kIsWeb) return 'Navegador Web';
    if (Platform.isAndroid) return 'Android (Samsung Galaxy / Dispositivo Móvil)';
    if (Platform.isIOS) return 'Apple iPhone / iPad';
    return 'Dispositivo Móvil';
  }
}

final biometricAuthService = BiometricAuthService();

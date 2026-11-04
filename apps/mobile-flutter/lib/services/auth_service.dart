import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';
import 'notification_service.dart';
import 'purchases_service.dart';

class User {
  final String id;
  final String email;
  final String displayName;

  User({required this.id, required this.email, required this.displayName});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      displayName: json['displayName'] ?? '',
    );
  }
}

class AuthService {
  static const String _webClientId =
      '711044721382-b7sfr639p6cfklv5cf8grmdckkp7130q.apps.googleusercontent.com';
  static const String _iosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  User? _currentUser;
  String? _activeFamilyId;
  bool _isGoogleInitialized = false;

  User? get currentUser => _currentUser;
  String? get activeFamilyId => _activeFamilyId;

  bool get isGoogleSignInSupported {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return true;
      case TargetPlatform.iOS:
        return _iosClientId.isNotEmpty;
      default:
        return false;
    }
  }

  Future<User> registerWithEmail(
    String displayName,
    String email,
    String password,
  ) async {
    final response = await ApiClient.request(
      '/auth/register',
      method: 'POST',
      authenticated: false,
      body: {
        'displayName': displayName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );

    await _applyAuthResult(response);
    return _currentUser!;
  }

  Future<User> signInWithEmail(String email, String password) async {
    final response = await ApiClient.request(
      '/auth/login',
      method: 'POST',
      authenticated: false,
      body: {'email': email.trim(), 'password': password},
    );

    await _applyAuthResult(response);
    return _currentUser!;
  }

  Future<User> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate(scopeHint: ['email', 'profile']);

      final GoogleSignInAuthentication auth = account.authentication;
      final String? idToken = auth.idToken;

      if (idToken == null) {
        throw Exception('No se pudo obtener el token de identidad de Google.');
      }

      final response = await ApiClient.request(
        '/auth/google',
        method: 'POST',
        authenticated: false,
        body: {'idToken': idToken},
      );

      await _applyAuthResult(response);
      return _currentUser!;
    } on GoogleSignInException catch (e) {
      throw Exception(_mapGoogleSignInError(e.toString()));
    } catch (e) {
      throw Exception(_mapGoogleSignInError(e.toString()));
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_isGoogleInitialized) return;

    await GoogleSignIn.instance.initialize(
      serverClientId: _webClientId,
      clientId: _iosClientId.isEmpty ? null : _iosClientId,
    );
    _isGoogleInitialized = true;
  }

  String _mapGoogleSignInError(String rawError) {
    final normalized = rawError.toLowerCase();

    if (normalized.contains('account reauth failed') ||
        normalized.contains('[16]')) {
      return 'No se pudo verificar tu cuenta con Google. Inténtalo de nuevo. Si el problema continúa, inicia sesión con tu correo o contacta a soporte.';
    }

    if (normalized.contains('canceled')) {
      return 'El inicio de sesión se canceló. Puedes intentarlo de nuevo cuando quieras.';
    }

    if (normalized.contains('googlesigninexception')) {
      return 'No se pudo iniciar sesión con Google. Inténtalo de nuevo o usa tu correo y contraseña.';
    }

    return 'No se pudo iniciar sesión con Google. Intenta de nuevo.';
  }

  Future<void> sendPasswordReset(String email) async {
    await ApiClient.request(
      '/auth/password-reset',
      method: 'POST',
      authenticated: false,
      body: {'email': email.trim()},
    );
  }

  Future<void> signOut() async {
    await ApiClient.setToken(null);
    await purchasesService.signOut();
    _currentUser = null;
    _activeFamilyId = null;
  }

  Future<User?> hydrateCurrentUser() async {
    final token = await ApiClient.getToken();
    if (token == null) return null;

    try {
      final response = await ApiClient.request('/me');
      if (response != null && response['user'] != null) {
        _currentUser = User.fromJson(response['user']);
        _activeFamilyId = response['activeFamilyId'];
        await purchasesService.setFamilyContext(
          userId: _currentUser!.id,
          familyId: _activeFamilyId,
        );
        syncFcmToken();
        notificationService.subscribeToFamilyTopic(_activeFamilyId);
        return _currentUser;
      }
    } catch (_) {
      await ApiClient.setToken(null);
      _currentUser = null;
      _activeFamilyId = null;
    }
    return null;
  }

  Future<void> syncFcmToken() async {
    try {
      final token = await notificationService.getFcmToken();
      if (token != null && token.isNotEmpty) {
        await ApiClient.request(
          '/users/fcm-token',
          method: 'POST',
          body: {'fcmToken': token},
        );
        debugPrint('[AuthService] Token FCM sincronizado con el backend exitosamente.');
      }
    } catch (e) {
      debugPrint('[AuthService] Sincronización pasiva de FCM Token omitida: $e');
    }
  }

  Future<void> refreshActiveFamilyId() async {
    try {
      final response = await ApiClient.request('/me');
      if (response != null) {
        _activeFamilyId = response['activeFamilyId'];
        final userId = _currentUser?.id;
        if (userId != null) {
          await purchasesService.setFamilyContext(
            userId: userId,
            familyId: _activeFamilyId,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _applyAuthResult(dynamic response) async {
    if (response != null &&
        response['token'] != null &&
        response['user'] != null) {
      await ApiClient.setToken(response['token']);
      _currentUser = User.fromJson(response['user']);
      await refreshActiveFamilyId();
      await purchasesService.setFamilyContext(
        userId: _currentUser!.id,
        familyId: _activeFamilyId,
      );
      syncFcmToken();
      notificationService.subscribeToFamilyTopic(_activeFamilyId);
    } else {
      throw Exception('Respuesta inválida del servidor');
    }
  }
}

final authService = AuthService();

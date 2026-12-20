import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'biometric_auth_service.dart';
import 'notification_service.dart';
import 'purchases_service.dart';

class LoginResult {
  final User? user;
  final bool requiresDeviceApproval;
  final String? challengeId;
  final String? challengeCode;
  final String? deviceName;
  final int? expiresInSeconds;

  LoginResult({
    this.user,
    this.requiresDeviceApproval = false,
    this.challengeId,
    this.challengeCode,
    this.deviceName,
    this.expiresInSeconds,
  });
}

class User {
  final String id;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? avatarId;

  User({
    required this.id,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.avatarId,
  });

  User copyWith({
    String? id,
    String? email,
    String? displayName,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? avatarId,
    bool clearAvatarId = false,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      avatarId: clearAvatarId ? null : (avatarId ?? this.avatarId),
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      displayName: json['displayName'] ?? '',
      photoUrl: json['photoUrl'] as String? ??
          json['photo_url'] as String? ??
          json['avatarUrl'] as String? ??
          json['avatar_url'] as String?,
      avatarId: json['avatarId'] as String? ?? json['avatar_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    if (photoUrl != null) 'photoUrl': photoUrl,
    if (avatarId != null) 'avatarId': avatarId,
  };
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

  @visibleForTesting
  void debugSetSession(User? user, String? familyId) {
    _currentUser = user;
    _activeFamilyId = familyId;
  }

  // Modo demo: solo memoria. No toca token, almacenamiento ni servidor.
  bool _inDemoSession = false;
  User? _backupUser;
  String? _backupFamilyId;

  /// Sustituye en memoria usuario/familia por los del demo, guardando los
  /// reales para restaurarlos en [endDemoSession].
  void beginDemoSession(User demoUser, String demoFamilyId) {
    if (_inDemoSession) return;
    _inDemoSession = true;
    _backupUser = _currentUser;
    _backupFamilyId = _activeFamilyId;
    _currentUser = demoUser;
    _activeFamilyId = demoFamilyId;
  }

  void endDemoSession() {
    if (!_inDemoSession) return;
    _inDemoSession = false;
    _currentUser = _backupUser;
    _activeFamilyId = _backupFamilyId;
    _backupUser = null;
    _backupFamilyId = null;
  }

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

  Future<LoginResult> signInWithEmail(String email, String password) async {
    final deviceId = await biometricAuthService.getOrCreateDeviceId();
    final fcmToken = await notificationService.getFcmToken();
    final deviceName = biometricAuthService.getDeviceModelName();

    final response = await ApiClient.request(
      '/auth/login',
      method: 'POST',
      authenticated: false,
      body: {
        'email': email.trim(),
        'password': password,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
      },
    );

    if (response != null && response['requiresDeviceApproval'] == true) {
      return LoginResult(
        requiresDeviceApproval: true,
        challengeId: response['challengeId'] as String?,
        challengeCode: response['challengeCode'] as String?,
        deviceName: response['deviceName'] as String?,
        expiresInSeconds: response['expiresInSeconds'] as int?,
      );
    }

    await _applyAuthResult(response);
    return LoginResult(user: _currentUser);
  }

  Future<bool> checkDeviceChallenge(String challengeId) async {
    final response = await ApiClient.request(
      '/auth/device-challenges/$challengeId/status',
      authenticated: false,
    );

    if (response != null && response['status'] == 'approved' && response['token'] != null) {
      await _applyAuthResult(response);
      return true;
    }
    return false;
  }

  Future<void> respondToDeviceChallenge(String challengeId, bool approve) async {
    await ApiClient.request(
      '/auth/device-challenges/$challengeId/respond',
      method: 'POST',
      body: {'action': approve ? 'approve' : 'reject'},
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await ApiClient.request(
      '/auth/change-password',
      method: 'POST',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    if (response != null && response['error'] != null) {
      throw Exception(response['message'] ?? response['error']);
    }
  }

  Future<User> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate(scopeHint: ['email', 'profile']);

      final GoogleSignInAuthentication auth = account.authentication;
      final String? idToken = auth.idToken;
      final String? photoUrl = account.photoUrl;

      if (idToken == null) {
        throw Exception('No se pudo obtener el token de identidad de Google.');
      }

      final response = await ApiClient.request(
        '/auth/google',
        method: 'POST',
        authenticated: false,
        body: {
          'idToken': idToken,
          if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
        },
      );

      await _applyAuthResult(response);
      if (photoUrl != null &&
          photoUrl.isNotEmpty &&
          _currentUser != null &&
          (_currentUser!.photoUrl == null || _currentUser!.photoUrl!.isEmpty) &&
          (_currentUser!.avatarId == null || _currentUser!.avatarId!.isEmpty)) {
        _currentUser = _currentUser!.copyWith(photoUrl: photoUrl);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cpmx_user_photo_url', photoUrl);
      }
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

  Future<User> updateProfile({
    String? displayName,
    String? avatarId,
    bool clearAvatarId = false,
    String? photoUrl,
    bool clearPhotoUrl = false,
  }) async {
    final body = <String, dynamic>{};
    if (displayName != null) body['displayName'] = displayName.trim();
    if (clearAvatarId) {
      body['avatarId'] = null;
    } else if (avatarId != null) {
      body['avatarId'] = avatarId;
    }
    if (clearPhotoUrl) {
      body['photoUrl'] = null;
    } else if (photoUrl != null) {
      body['photoUrl'] = photoUrl;
    }

    final response = await ApiClient.request(
      '/me',
      method: 'PATCH',
      body: body,
    );
    if (response == null || response['user'] == null) {
      throw Exception('No se pudo actualizar el perfil.');
    }
    if (response['token'] != null) {
      await ApiClient.setToken(response['token'] as String);
    }
    _currentUser = User.fromJson(Map<String, dynamic>.from(response['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    if (_currentUser!.photoUrl != null && _currentUser!.photoUrl!.isNotEmpty) {
      await prefs.setString('cpmx_user_photo_url', _currentUser!.photoUrl!);
    } else {
      await prefs.remove('cpmx_user_photo_url');
    }
    return _currentUser!;
  }

  Future<User> uploadProfilePhoto({
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    final response = await ApiClient.uploadProfilePhoto(
      bytes: bytes,
      filename: filename,
      contentType: contentType,
    );
    if (response == null || response['user'] == null) {
      throw Exception('No se pudo subir la foto de perfil.');
    }
    _currentUser = User.fromJson(Map<String, dynamic>.from(response['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    if (_currentUser!.photoUrl != null && _currentUser!.photoUrl!.isNotEmpty) {
      await prefs.setString('cpmx_user_photo_url', _currentUser!.photoUrl!);
    }
    return _currentUser!;
  }

  Future<User> deleteProfilePhoto() async {
    final response = await ApiClient.request(
      '/me/photo',
      method: 'DELETE',
      body: const {},
    );
    if (response == null || response['user'] == null) {
      throw Exception('No se pudo quitar la foto de perfil.');
    }
    _currentUser = User.fromJson(Map<String, dynamic>.from(response['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cpmx_user_photo_url');
    return _currentUser!;
  }

  Future<void> signOut() async {
    if (_inDemoSession) return; // el demo nunca cierra una sesion real
    await ApiClient.setToken(null);
    await purchasesService.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cpmx_user_photo_url');
    _currentUser = null;
    _activeFamilyId = null;
  }

  Future<User?> hydrateCurrentUser() async {
    final token = await ApiClient.getToken();
    if (token == null) return null;

    try {
      final response = await ApiClient.request('/me');
      if (response != null && response['user'] != null) {
        final rawUser = Map<String, dynamic>.from(response['user'] as Map);
        _currentUser = User.fromJson(rawUser);
        final prefs = await SharedPreferences.getInstance();
        final serverDefinesPhoto =
            rawUser.containsKey('photoUrl') || rawUser.containsKey('photo_url');
        final serverPhoto = _currentUser!.photoUrl;
        if (serverPhoto != null && serverPhoto.isNotEmpty) {
          await prefs.setString('cpmx_user_photo_url', serverPhoto);
        } else if (serverDefinesPhoto) {
          await prefs.remove('cpmx_user_photo_url');
        } else {
          final cachedPhoto = prefs.getString('cpmx_user_photo_url');
          if (cachedPhoto != null && cachedPhoto.isNotEmpty) {
            _currentUser = _currentUser!.copyWith(photoUrl: cachedPhoto);
          }
        }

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

  Future<List<Map<String, dynamic>>> getTrustedDevices() async {
    final response = await ApiClient.request('/users/devices');
    if (response is List) {
      return response.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    }
    return [];
  }

  Future<void> revokeDevice(String deviceId) async {
    await ApiClient.request(
      '/users/devices/$deviceId',
      method: 'DELETE',
    );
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

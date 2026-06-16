import 'api_client.dart';
import 'purchases_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
  User? _currentUser;
  String? _activeFamilyId;

  User? get currentUser => _currentUser;
  String? get activeFamilyId => _activeFamilyId;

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

  bool _isGoogleInitialized = false;

  Future<User> signInWithGoogle() async {
    if (!_isGoogleInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId:
            '711044721382-b7sfr639p6cfklv5cf8grmdckkp7130q.apps.googleusercontent.com',
      );
      _isGoogleInitialized = true;
    }

    // Forzamos el cierre de sesión local para asegurar que se muestre el diálogo
    await GoogleSignIn.instance.signOut();

    try {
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
    } catch (e) {
      if (e.toString().contains('Canceled')) {
        throw Exception('El inicio de sesión fue cancelado.');
      }
      rethrow;
    }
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
    _currentUser = null;
  }

  Future<User?> hydrateCurrentUser() async {
    final token = await ApiClient.getToken();
    if (token == null) return null;

    try {
      final response = await ApiClient.request('/me');
      if (response != null && response['user'] != null) {
        _currentUser = User.fromJson(response['user']);
        _activeFamilyId = response['activeFamilyId'];
        // Inicializar RevenueCat con el userId del usuario autenticado
        await purchasesService.init(_currentUser!.id);
        return _currentUser;
      }
    } catch (e) {
      await ApiClient.setToken(null);
      _currentUser = null;
      _activeFamilyId = null;
    }
    return null;
  }

  Future<void> refreshActiveFamilyId() async {
    try {
      final response = await ApiClient.request('/me');
      if (response != null) {
        _activeFamilyId = response['activeFamilyId'];
      }
    } catch (_) {}
  }

  Future<void> _applyAuthResult(dynamic response) async {
    if (response != null &&
        response['token'] != null &&
        response['user'] != null) {
      await ApiClient.setToken(response['token']);
      _currentUser = User.fromJson(response['user']);
      // Obtener el family ID inmediatamente después de iniciar sesión
      await refreshActiveFamilyId();
      // Inicializar RevenueCat con el userId del usuario autenticado
      await purchasesService.init(_currentUser!.id);
    } else {
      throw Exception('Respuesta inválida del servidor');
    }
  }
}

// Instancia global singleton-like
final authService = AuthService();

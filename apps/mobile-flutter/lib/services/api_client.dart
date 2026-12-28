import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../demo/demo_backend.dart';
import '../demo/demo_mode.dart';

/// El backend respondio 401: el token expiro o ya no es valido.
class AuthExpiredException implements Exception {
  final String message;
  AuthExpiredException([this.message = 'Tu sesión expiró. Inicia sesión de nuevo.']);
  @override
  String toString() => message;
}

class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://coparenting-api.caalisolutions.com',
  );
  static const Duration _requestTimeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 60);
  static const String _tokenKey = 'coparentingmx.api.authToken';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static final http.Client _sharedClient = http.Client();

  /// Se dispara (incrementa) cuando el backend responde 401 con un token
  /// presente: la sesion murio y hay que forzar logout + volver a login.
  static final ValueNotifier<int> sessionExpiredSignal = ValueNotifier<int>(0);
  static bool _sessionExpiredHandled = false;

  static Future<String?> getToken() async {
    // Demo: nunca exponer ni leer el token de una sesion real.
    if (DemoMode.instance.active) return null;
    try {
      // 1. Intentar leer desde almacenamiento seguro
      final secureToken = await _secureStorage.read(key: _tokenKey);
      if (secureToken != null && secureToken.isNotEmpty) {
        return secureToken;
      }

      // 2. Migración transparente desde SharedPreferences legacy si existía
      final prefs = await SharedPreferences.getInstance();
      final legacyToken = prefs.getString(_tokenKey);
      if (legacyToken != null && legacyToken.isNotEmpty) {
        await _secureStorage.write(key: _tokenKey, value: legacyToken);
        await prefs.remove(_tokenKey);
        return legacyToken;
      }

      return null;
    } catch (e) {
      debugPrint('Error leyendo token de autenticación: $e');
      return null;
    }
  }

  static Future<void> setToken(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);

      if (token == null || token.isEmpty) {
        await _secureStorage.delete(key: _tokenKey);
      } else {
        await _secureStorage.write(key: _tokenKey, value: token);
        // Token nuevo (login): la siguiente expiracion debe volver a avisar.
        _sessionExpiredHandled = false;
      }
    } catch (e) {
      debugPrint('Error guardando token de autenticación: $e');
    }
  }

  static Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    // Modo demo: respuesta local, cero red.
    if (DemoMode.instance.active) {
      return DemoBackend.instance.handle(method, path, body: body);
    }
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{'Content-Type': 'application/json'};

    if (authenticated) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    late final http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      response = await (() async {
        final streamedResponse = await _sharedClient.send(request);
        return http.Response.fromStream(streamedResponse);
      })().timeout(_requestTimeout);
    } on TimeoutException {
      throw Exception(
        'El servidor tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } catch (e) {
      throw Exception('Error de conexión con el servidor: $e');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.statusCode == 204 || response.body.isEmpty) {
        return null;
      }
      return jsonDecode(response.body);
    } else {
      if (response.statusCode == 401 && authenticated) {
        if (!_sessionExpiredHandled) {
          _sessionExpiredHandled = true;
          await setToken(null);
          sessionExpiredSignal.value++;
        }
        throw AuthExpiredException();
      }
      // Intentar extraer mensaje de error estructurado
      String errorMessage = 'Error en la petición: ${response.statusCode}';
      try {
        final errorBody = jsonDecode(response.body);

        // Si el backend envía validaciones (Zod/issues)
        if (errorBody['issues'] != null && errorBody['issues'] is List) {
          final issues = errorBody['issues'] as List;
          errorMessage = issues
              .map((e) => e['message']?.toString() ?? 'Error de validación')
              .join('\n');
        }
        // Fallback al error principal
        else if (errorBody['error'] != null) {
          errorMessage = errorBody['error'];
          if (errorMessage == 'invalid_request') {
            errorMessage = 'Petición inválida o faltan datos.';
          } else if (errorMessage == 'invalid_credentials') {
            errorMessage = 'Correo electrónico o contraseña incorrectos.';
          }
        }
      } catch (_) {}
      throw Exception(errorMessage);
    }
  }

  /// Sin contentType, MultipartFile manda application/octet-stream y el API
  /// lo rechaza (unsupported_file_type). Se infiere por extension.
  @visibleForTesting
  static MediaType? contentTypeFromName(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0) return null;
    switch (filename.substring(dot + 1).toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'gif':
        return MediaType('image', 'gif');
      case 'heic':
        return MediaType('image', 'heic');
      case 'pdf':
        return MediaType('application', 'pdf');
      case 'mp4':
        return MediaType('video', 'mp4');
      case 'mov':
        return MediaType('video', 'quicktime');
    }
    return null;
  }

  /// Descarga el cuerpo binario de un archivo del API (token fresco, con
  /// timeout). Lanza [AuthExpiredException] si la sesion expiro.
  static Future<Uint8List> downloadBytes(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final token = await getToken();
    final headers = <String, String>{
      if (token != null) 'Authorization': 'Bearer $token',
    };
    http.Response response;
    try {
      response = await _sharedClient.get(uri, headers: headers).timeout(_requestTimeout);
    } on TimeoutException {
      throw Exception('La descarga tardó demasiado. Revisa tu conexión e inténtalo de nuevo.');
    }
    if (response.statusCode == 401) {
      if (!_sessionExpiredHandled) {
        _sessionExpiredHandled = true;
        await setToken(null);
        sessionExpiredSignal.value++;
      }
      throw AuthExpiredException();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Error descargando archivo: ${response.statusCode}');
    }
    return response.bodyBytes;
  }

  /// Resuelve rutas relativas del API (como `/avatars/...`) usando [baseUrl].
  static String? resolveUrl(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('/')) return '$baseUrl$trimmed';
    return trimmed;
  }

  /// Sube la foto de perfil del usuario autenticado (`POST /me/photo`).
  static Future<dynamic> uploadProfilePhoto({
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('upload /me/photo');
    final uri = Uri.parse('$baseUrl/me/photo');
    final token = await getToken();
    final request = http.MultipartRequest('POST', uri);

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: (contentType != null && contentType.isNotEmpty)
            ? MediaType.parse(contentType)
            : contentTypeFromName(filename),
      ),
    );

    try {
      final response = await (() async {
        final streamedResponse = await _sharedClient.send(request);
        return http.Response.fromStream(streamedResponse);
      })().timeout(_uploadTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Error subiendo foto de perfil: ${response.statusCode} - ${response.body}',
        );
      }
    } on TimeoutException {
      throw Exception(
        'La carga tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } catch (e) {
      throw Exception('Error de conexión al subir foto: $e');
    }
  }

  static Future<dynamic> uploadFile(
    String path, {
    required String folder,
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('upload $path');
    final uri = Uri.parse('$baseUrl$path');
    final token = await getToken();
    final request = http.MultipartRequest('POST', uri);

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields['folder'] = folder;
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: (contentType != null && contentType.isNotEmpty)
            ? MediaType.parse(contentType)
            : contentTypeFromName(filename),
      ),
    );

    try {
      final response = await (() async {
        final streamedResponse = await _sharedClient.send(request);
        return http.Response.fromStream(streamedResponse);
      })().timeout(_uploadTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Error subiendo archivo: ${response.statusCode} - ${response.body}',
        );
      }
    } on TimeoutException {
      throw Exception(
        'La carga tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } catch (e) {
      throw Exception('Error de conexión al subir archivo: $e');
    }
  }
}

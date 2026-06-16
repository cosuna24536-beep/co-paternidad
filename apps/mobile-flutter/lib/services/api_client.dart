import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String baseUrl = 'https://coparenting-api.caalisolutions.com';
  static const String _tokenKey = 'coparentingmx.api.authToken';

  static Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    } catch (e) {
      debugPrint('Shared prefs read error: $e');
      return null;
    }
  }

  static Future<void> setToken(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token == null) {
        await prefs.remove(_tokenKey);
      } else {
        await prefs.setString(_tokenKey, token);
      }
    } catch (e) {
      debugPrint('Shared prefs write error: $e');
    }
  }

  static Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (authenticated) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      if (method == 'POST') {
        response = await http.post(uri, headers: headers, body: body != null ? jsonEncode(body) : null);
      } else if (method == 'PUT') {
        response = await http.put(uri, headers: headers, body: body != null ? jsonEncode(body) : null);
      } else if (method == 'DELETE') {
        response = await http.delete(uri, headers: headers);
      } else {
        response = await http.get(uri, headers: headers);
      }
    } catch (e) {
      throw Exception('Error de conexión con el servidor: $e');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.statusCode == 204 || response.body.isEmpty) {
        return null;
      }
      return jsonDecode(response.body);
    } else {
      // Intentar extraer mensaje de error estructurado
      String errorMessage = 'Error en la petición: ${response.statusCode}';
      try {
        final errorBody = jsonDecode(response.body);
        
        // Si el backend envía validaciones (Zod/issues)
        if (errorBody['issues'] != null && errorBody['issues'] is List) {
          final issues = errorBody['issues'] as List;
          errorMessage = issues.map((e) => e['message']?.toString() ?? 'Error de validación').join('\\n');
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

  static Future<dynamic> uploadFile(
    String path, {
    required String folder,
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final token = await getToken();
    final request = http.MultipartRequest('POST', uri);
    
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    request.fields['folder'] = folder;
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: filename,
      contentType: (contentType != null && contentType.isNotEmpty)
          ? MediaType.parse(contentType)
          : null,
    ));
    
    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error subiendo archivo: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error de conexión al subir archivo: $e');
    }
  }
}

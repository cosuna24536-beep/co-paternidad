import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de almacenamiento en caché local para disponibilidad fuera de línea (Offline Mode).
class OfflineCacheService {
  static final OfflineCacheService _instance = OfflineCacheService._internal();
  factory OfflineCacheService() => _instance;
  OfflineCacheService._internal();

  static const String _prefix = 'cpmx_cache_';

  /// Guarda cualquier estructura serializable en caché local con marca de tiempo.
  Future<void> set(String key, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': data,
      });
      await prefs.setString('$_prefix$key', payload);
    } catch (e) {
      debugPrint('Error guardando en caché offline ($key): $e');
    }
  }

  /// Recupera los datos de la caché local junto con su antigüedad.
  Future<CachedResult?> get(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$key');
      if (raw == null) return null;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final timestamp = decoded['timestamp'] as int? ?? 0;
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final age = DateTime.now().difference(cachedAt);

      return CachedResult(
        data: decoded['data'],
        cachedAt: cachedAt,
        age: age,
      );
    } catch (e) {
      debugPrint('Error leyendo de caché offline ($key): $e');
      return null;
    }
  }

  /// Elimina una clave de la caché.
  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$key');
  }

  /// Limpia toda la caché de la aplicación (por ejemplo, al cerrar sesión).
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}

class CachedResult {
  final dynamic data;
  final DateTime cachedAt;
  final Duration age;

  const CachedResult({
    required this.data,
    required this.cachedAt,
    required this.age,
  });

  String get humanAge {
    if (age.inMinutes < 1) return 'hace un momento';
    if (age.inMinutes < 60) return 'hace ${age.inMinutes} min';
    if (age.inHours < 24) return 'hace ${age.inHours} h';
    return 'hace ${age.inDays} d';
  }
}

final offlineCache = OfflineCacheService();

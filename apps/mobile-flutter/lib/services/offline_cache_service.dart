import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../demo/demo_mode.dart';

/// Servicio de almacenamiento en caché local para disponibilidad fuera de línea (Offline Mode).
class OfflineCacheService {
  static final OfflineCacheService _instance = OfflineCacheService._internal();
  factory OfflineCacheService() => _instance;
  OfflineCacheService._internal();

  static const String _prefix = 'cpmx_cache_';

  /// Guarda cualquier estructura serializable en caché local con marca de tiempo.
  Future<void> set(String key, dynamic data) async {
    if (DemoMode.instance.active) return; // demo: nada se persiste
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
    if (DemoMode.instance.active) return null;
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
    if (DemoMode.instance.active) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$key');
  }

  /// Limpia toda la caché de la aplicación (por ejemplo, al cerrar sesión).
  Future<void> clearAll() async {
    if (DemoMode.instance.active) return;
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
    await prefs.remove(_queueKey);
  }

  static const String _queueKey = 'cpmx_offline_mutations_queue';

  /// Encola una acción/mutación pendiente para ser enviada cuando se recupere la conexión.
  Future<void> enqueueMutation({
    required String action,
    required Map<String, dynamic> payload,
  }) async {
    if (DemoMode.instance.active) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_queueKey);
      final List<dynamic> list = raw != null ? jsonDecode(raw) : [];

      list.add({
        'id': '${DateTime.now().millisecondsSinceEpoch}_${list.length}',
        'action': action,
        'payload': payload,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_queueKey, jsonEncode(list));
      debugPrint('Acción encolada para offline: $action');
    } catch (e) {
      debugPrint('Error encolando mutación offline: $e');
    }
  }

  /// Lista de mutaciones pendientes por sincronizar
  Future<List<Map<String, dynamic>>> getPendingMutations() async {
    if (DemoMode.instance.active) return [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_queueKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// Procesa la cola offline mediante un callback despachador
  Future<int> processOfflineQueue(
    Future<bool> Function(String action, Map<String, dynamic> payload) dispatcher,
  ) async {
    if (DemoMode.instance.active) return 0;
    final mutations = await getPendingMutations();
    if (mutations.isEmpty) return 0;

    final remaining = <Map<String, dynamic>>[];
    int syncedCount = 0;

    for (final item in mutations) {
      final action = item['action'] as String? ?? '';
      final payload = Map<String, dynamic>.from(item['payload'] as Map? ?? {});
      try {
        final success = await dispatcher(action, payload);
        if (success) {
          syncedCount++;
        } else {
          remaining.add(item);
        }
      } catch (_) {
        remaining.add(item);
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(remaining));
    return syncedCount;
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

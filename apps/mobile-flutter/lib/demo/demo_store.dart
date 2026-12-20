import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Topes del demo editable. Suficientes para familiarizarse, evitan que el
/// almacén local crezca sin control.
class DemoLimits {
  static const int maxChildren = 3;
  static const int maxExpenses = 30;
  static const int maxEvents = 20;
  static const int maxMessages = 40;
  static const int maxDiary = 20;
  static const int maxNameLength = 24;
  static const int maxTextLength = 280;
}

/// Almacén local propio del demo. Única clave: [storageKey] en
/// SharedPreferences (JSON). No toca token, personalización Fase B, coach
/// marks, caché offline ni borradores reales. Nunca sale a la red.
class DemoStore {
  DemoStore._();
  static final DemoStore instance = DemoStore._();

  static const String storageKey = 'demo_state_v1';

  static const String defaultMe = 'Valeria Ríos';
  static const String defaultOther = 'Diego Herrera';
  static const List<String> defaultChildren = ['Emilia', 'Leo'];

  String meName = defaultMe;
  String otherName = defaultOther;
  List<String> children = List<String>.of(defaultChildren);

  /// El usuario ya vio la invitación «Usar mis nombres».
  bool namesPromptSeen = false;

  /// Datos creados por el usuario dentro del demo.
  final List<Map<String, dynamic>> expenses = [];
  final List<Map<String, dynamic>> events = [];
  final List<Map<String, dynamic>> messages = [];
  final List<Map<String, dynamic>> diary = [];

  /// Ids de ejemplo (semilla) que el usuario borró o canceló.
  final Set<String> removedSeedIds = {};
  final Set<String> cancelledEventIds = {};

  int _seq = 0;

  bool get isCustomized =>
      meName != defaultMe ||
      otherName != defaultOther ||
      !listEquals(children, defaultChildren);

  bool get hasUserData =>
      expenses.isNotEmpty ||
      events.isNotEmpty ||
      messages.isNotEmpty ||
      diary.isNotEmpty ||
      removedSeedIds.isNotEmpty ||
      cancelledEventIds.isNotEmpty;

  String nextId(String prefix) {
    _seq++;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_seq';
  }

  /// Nombre válido: recortado, sin vacío, tope de longitud.
  static String cleanName(String raw, String fallback) {
    final t = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return fallback;
    return t.length > DemoLimits.maxNameLength
        ? t.substring(0, DemoLimits.maxNameLength)
        : t;
  }

  /// Aplica nombres (1 a 3 hijos). Los datos creados se conservan.
  void setNames({
    required String me,
    required String other,
    required List<String> kids,
  }) {
    meName = cleanName(me, defaultMe);
    otherName = cleanName(other, defaultOther);
    final cleaned = [
      for (final k in kids)
        if (k.trim().isNotEmpty) cleanName(k, ''),
    ].take(DemoLimits.maxChildren).toList();
    children = cleaned.isEmpty ? List<String>.of(defaultChildren) : cleaned;
    namesPromptSeen = true;
    _persist();
  }

  void markPromptSeen() {
    if (namesPromptSeen) return;
    namesPromptSeen = true;
    _persist();
  }

  /// Vuelve a la familia y datos de ejemplo. Conserva que la invitación ya se
  /// mostró para no insistir.
  void reset() {
    meName = defaultMe;
    otherName = defaultOther;
    children = List<String>.of(defaultChildren);
    expenses.clear();
    events.clear();
    messages.clear();
    diary.clear();
    removedSeedIds.clear();
    cancelledEventIds.clear();
    _persist();
  }

  /// Añade respetando el tope; devuelve false si se alcanzó.
  bool add(List<Map<String, dynamic>> list, int max, Map<String, dynamic> v) {
    if (list.length >= max) return false;
    list.add(v);
    _persist();
    return true;
  }

  void touch() => _persist();

  // ── Persistencia ───────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
    'v': 1,
    'meName': meName,
    'otherName': otherName,
    'children': children,
    'namesPromptSeen': namesPromptSeen,
    'expenses': expenses,
    'events': events,
    'messages': messages,
    'diary': diary,
    'removedSeedIds': removedSeedIds.toList(),
    'cancelledEventIds': cancelledEventIds.toList(),
  };

  void _fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) => [
      for (final e in (j[k] as List? ?? const []))
        if (e is Map) Map<String, dynamic>.from(e),
    ];
    meName = cleanName('${j['meName'] ?? ''}', defaultMe);
    otherName = cleanName('${j['otherName'] ?? ''}', defaultOther);
    final kids = [
      for (final k in (j['children'] as List? ?? const []))
        if ('$k'.trim().isNotEmpty) cleanName('$k', ''),
    ].take(DemoLimits.maxChildren).toList();
    children = kids.isEmpty ? List<String>.of(defaultChildren) : kids;
    namesPromptSeen = j['namesPromptSeen'] == true;
    expenses
      ..clear()
      ..addAll(list('expenses').take(DemoLimits.maxExpenses));
    events
      ..clear()
      ..addAll(list('events').take(DemoLimits.maxEvents));
    messages
      ..clear()
      ..addAll(list('messages').take(DemoLimits.maxMessages));
    diary
      ..clear()
      ..addAll(list('diary').take(DemoLimits.maxDiary));
    removedSeedIds
      ..clear()
      ..addAll((j['removedSeedIds'] as List? ?? const []).map((e) => '$e'));
    cancelledEventIds
      ..clear()
      ..addAll((j['cancelledEventIds'] as List? ?? const []).map((e) => '$e'));
  }

  /// Carga el estado guardado (si hay). Idempotente.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) _fromJson(Map<String, dynamic>.from(decoded));
    } catch (e) {
      debugPrint('[Demo] estado local ilegible, se usa el de ejemplo: $e');
    }
  }

  void _persist() {
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(storageKey, jsonEncode(toJson()));
      } catch (e) {
        debugPrint('[Demo] no se pudo guardar el estado local: $e');
      }
    }());
  }

  /// Solo pruebas: vuelve a memoria limpia sin tocar el disco.
  @visibleForTesting
  void debugResetMemory() {
    meName = defaultMe;
    otherName = defaultOther;
    children = List<String>.of(defaultChildren);
    namesPromptSeen = false;
    expenses.clear();
    events.clear();
    messages.clear();
    diary.clear();
    removedSeedIds.clear();
    cancelledEventIds.clear();
  }
}

import 'package:shared_preferences/shared_preferences.dart';

import '../demo/demo_mode.dart';

/// Cambio de custodia YA confirmado (intercambio aceptado) que el usuario
/// actual aun no ha marcado como "Entendido" en este dispositivo.
///
/// Datos existentes en `custody_swap_requests`: fecha original, fecha nueva,
/// quien lo pidio y quien lo confirmo. NO existen hora ni lugar del cambio ni
/// el reconocimiento del otro progenitor en servidor; por eso el "Entendido"
/// es LOCAL (solo oculta la tarjeta en este dispositivo) y no se promete que
/// el otro lo vea.
class CustodyChange {
  final String swapId;
  final String requesterId;
  final String requesterName;
  final String confirmerName;
  final String originalDate;
  final String newDate;

  const CustodyChange({
    required this.swapId,
    required this.requesterId,
    required this.requesterName,
    required this.confirmerName,
    required this.originalDate,
    required this.newDate,
  });

  /// Cambios aceptados, mas recientes primero, que el usuario no ha
  /// reconocido y que NO confirmo el mismo (quien confirma ya lo sabe).
  /// Ventana: ultimos [windowDays] dias desde `responded_at` (si falta, se
  /// incluye). Fechas con formato yyyy-MM-dd.
  static List<CustodyChange> pending({
    required List<Map<String, dynamic>> swaps,
    required String? currentUserId,
    required Set<String> acknowledged,
    DateTime? now,
    int windowDays = 7,
  }) {
    final today = now ?? DateTime.now();
    final out = <CustodyChange>[];
    for (final s in swaps) {
      if (s['status'] != 'accepted') continue;
      final id = s['id']?.toString();
      if (id == null || acknowledged.contains(id)) continue;
      if (currentUserId != null && s['responded_by_id'] == currentUserId) {
        continue;
      }
      final at = DateTime.tryParse('${s['responded_at'] ?? ''}');
      if (at != null && today.difference(at.toLocal()).inDays > windowDays) {
        continue;
      }
      final original = s['original_date']?.toString();
      final proposed = (s['proposed_date'] ?? s['counter_date'])?.toString();
      if (original == null || proposed == null) continue;
      out.add(
        CustodyChange(
          swapId: id,
          requesterId: '${s['requester_id'] ?? ''}',
          requesterName: '${s['requester_name'] ?? 'El otro progenitor'}',
          confirmerName: '${s['responded_by_name'] ?? 'El otro progenitor'}',
          originalDate: original,
          newDate: proposed,
        ),
      );
    }
    return out;
  }

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static String shortDate(String ymd) {
    final p = ymd.split('-');
    if (p.length != 3) return ymd;
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (m == null || d == null || m < 1 || m > 12) return ymd;
    return '$d ${_months[m - 1]}';
  }

  String get title => 'Cambio de custodia confirmado';

  /// Sin culpar ni asumir roles: usa los nombres.
  String get message =>
      '$confirmerName confirmó el cambio del ${shortDate(originalDate)} al '
      '${shortDate(newDate)}. El calendario ya lo refleja.';
}

/// Reconocimientos locales ("Entendido"). Sin red; en demo no persiste.
class CustodyChangeAckStore {
  static const _key = 'custody_change_ack_v1';

  static Future<Set<String>> load() async {
    if (DemoMode.instance.active) return <String>{};
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const <String>[]).toSet();
  }

  static Future<void> acknowledge(String swapId) async {
    if (DemoMode.instance.active) return;
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_key) ?? <String>[]).toSet()..add(swapId);
    // Conserva solo los ultimos 50 para no crecer sin limite.
    final list = set.toList();
    final trimmed = list.length > 50 ? list.sublist(list.length - 50) : list;
    await prefs.setStringList(_key, trimmed);
  }
}

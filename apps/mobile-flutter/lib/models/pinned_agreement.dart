import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../demo/demo_mode.dart';

/// Acuerdo fijado encima del chat. Marca LOCAL (este dispositivo, por
/// familia): el servidor no tiene campo para fijar mensajes, asi que no se
/// sincroniza con el otro progenitor. La UI lo dice. Ver collab/STATE.md.
class PinnedAgreement {
  final String messageId;
  final String text;
  final DateTime? messageAt;
  final String? pinnedById;
  final String pinnedByName;
  final DateTime pinnedAt;

  const PinnedAgreement({
    required this.messageId,
    required this.text,
    required this.messageAt,
    required this.pinnedById,
    required this.pinnedByName,
    required this.pinnedAt,
  });

  Map<String, dynamic> toJson() => {
    'messageId': messageId,
    'text': text,
    'messageAt': messageAt?.toIso8601String(),
    'pinnedById': pinnedById,
    'pinnedByName': pinnedByName,
    'pinnedAt': pinnedAt.toIso8601String(),
  };

  static PinnedAgreement? fromJson(Map<String, dynamic> j) {
    final id = j['messageId']?.toString();
    final at = DateTime.tryParse('${j['pinnedAt']}');
    if (id == null || id.isEmpty || at == null) return null;
    return PinnedAgreement(
      messageId: id,
      text: (j['text'] ?? '').toString(),
      messageAt: DateTime.tryParse('${j['messageAt']}'),
      pinnedById: j['pinnedById']?.toString(),
      pinnedByName: (j['pinnedByName'] ?? '').toString(),
      pinnedAt: at,
    );
  }

  /// "Tú" si fijaste tu, si no el nombre guardado.
  String pinnedByLabel(String? myUserId) =>
      (pinnedById != null && pinnedById == myUserId)
      ? 'Tú'
      : (pinnedByName.isEmpty ? 'Otro progenitor' : pinnedByName);
}

/// Texto corto para el banner (sin cortar palabras a la mitad en lo posible).
String pinnedSnippet(String text, {int max = 140}) {
  final t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (t.length <= max) return t;
  final cut = t.substring(0, max);
  final sp = cut.lastIndexOf(' ');
  return '${(sp > max ~/ 2 ? cut.substring(0, sp) : cut).trimRight()}…';
}

class PinnedAgreementStore {
  static final Map<String, PinnedAgreement> _demoMemory = {};
  static String _key(String familyId) => 'pinned_agreement_v1_$familyId';

  static Future<PinnedAgreement?> load(String familyId) async {
    if (DemoMode.instance.active) return _demoMemory[familyId];
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key(familyId));
    if (raw == null) return null;
    try {
      return PinnedAgreement.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String familyId, PinnedAgreement a) async {
    if (DemoMode.instance.active) {
      _demoMemory[familyId] = a;
      return;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString(_key(familyId), jsonEncode(a.toJson()));
  }

  static Future<void> clear(String familyId) async {
    if (DemoMode.instance.active) {
      _demoMemory.remove(familyId);
      return;
    }
    final p = await SharedPreferences.getInstance();
    await p.remove(_key(familyId));
  }
}

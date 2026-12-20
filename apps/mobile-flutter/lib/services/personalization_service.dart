import '../demo/demo_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole { mama, papa, otro }

enum FirstGoal { custodia, gastos, comunicacion }

/// Respuestas de personalizacion (Onboarding Fase B).
/// Persistencia SOLO LOCAL (SharedPreferences): el perfil/API no tiene campos
/// para estas respuestas y no se hace migracion. Si se quisiera sincronizar
/// entre dispositivos habria que ampliar `PATCH /me`, fuera de esta fase.
@immutable
class Personalization {
  final UserRole? role;
  final int? childrenCount; // 1, 2 o 3 (3 = «3 o más»)
  final FirstGoal? goal;

  const Personalization({this.role, this.childrenCount, this.goal});

  static const empty = Personalization();

  bool get isEmpty => role == null && childrenCount == null && goal == null;

  /// Tratamiento para textos de apoyo («mamá», «papá») o null si es «otro»/vacio.
  /// No se usa en textos de custodia legal (esos siguen en «Progenitor A/B»).
  String? get roleWord => switch (role) {
    UserRole.mama => 'mamá',
    UserRole.papa => 'papá',
    _ => null,
  };

  bool get expectsSeveralChildren => (childrenCount ?? 1) >= 2;
}

/// Pasos del checklist «Primeros pasos» que la personalizacion puede priorizar.
enum FirstStepId { family, child, custody, invite, activity }

/// Paso que se destaca primero segun el objetivo elegido.
FirstStepId? stepForGoal(FirstGoal? goal) => switch (goal) {
  FirstGoal.custodia => FirstStepId.custody,
  FirstGoal.gastos => FirstStepId.activity,
  FirstGoal.comunicacion => FirstStepId.invite,
  null => null,
};

/// Ordena los pasos poniendo primero el del objetivo elegido (si esta
/// pendiente). Estable: el resto conserva su orden. Sin objetivo, no cambia.
List<FirstStepId> orderFirstSteps(
  List<FirstStepId> base,
  Personalization p, {
  required bool Function(FirstStepId) isDone,
}) {
  final goalStep = stepForGoal(p.goal);
  if (goalStep == null || !base.contains(goalStep) || isDone(goalStep)) {
    return List.of(base);
  }
  return [goalStep, ...base.where((e) => e != goalStep)];
}

/// Subtitulo del checklist con el rol cuando se conoce; null = texto por defecto.
String? firstStepsSubtitle(int done, int total, Personalization p) {
  final word = p.roleWord;
  if (word == null) return null;
  return '$done de $total listos · Vamos paso a paso, $word';
}

class PersonalizationService {
  static const String _roleKey = 'cpmx_pers_role_';
  static const String _kidsKey = 'cpmx_pers_kids_';
  static const String _goalKey = 'cpmx_pers_goal_';
  static const String _doneKey = 'cpmx_pers_done_';

  Future<SharedPreferences?> _prefs() async {
    if (DemoMode.instance.active) return null;
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('[PersonalizationService] prefs no disponible: $e');
      return null;
    }
  }

  String _s(String? userId) =>
      (userId == null || userId.trim().isEmpty) ? 'default' : userId.trim();

  Future<Personalization> load({String? userId}) async {
    final p = await _prefs();
    if (p == null) return Personalization.empty;
    final s = _s(userId);
    final role = p.getString('$_roleKey$s');
    final goal = p.getString('$_goalKey$s');
    return Personalization(
      role: UserRole.values.where((e) => e.name == role).firstOrNull,
      childrenCount: p.getInt('$_kidsKey$s'),
      goal: FirstGoal.values.where((e) => e.name == goal).firstOrNull,
    );
  }

  /// Guarda solo las respuestas dadas; las omitidas no se escriben.
  Future<void> save(Personalization value, {String? userId}) async {
    final p = await _prefs();
    if (p == null) return;
    final s = _s(userId);
    if (value.role != null) await p.setString('$_roleKey$s', value.role!.name);
    if (value.childrenCount != null) {
      await p.setInt('$_kidsKey$s', value.childrenCount!);
    }
    if (value.goal != null) await p.setString('$_goalKey$s', value.goal!.name);
  }

  /// Marca el paso como atendido (respondido u omitido) para no reinsistir.
  Future<void> markStepDone({String? userId}) async {
    final p = await _prefs();
    await p?.setBool('$_doneKey${_s(userId)}', true);
  }

  Future<bool> isStepDone({String? userId}) async {
    final p = await _prefs();
    return p?.getBool('$_doneKey${_s(userId)}') ?? false;
  }
}

final personalizationService = PersonalizationService();

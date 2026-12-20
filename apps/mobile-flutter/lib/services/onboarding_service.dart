import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../demo/demo_mode.dart';

/// Persiste el estado local de Onboarding Fase A:
/// - si el tour inicial ya fue visto;
/// - si el usuario cerró/pospuso el checklist «Primeros pasos»;
/// - si ya se compartió una invitación familiar desde este dispositivo;
/// - qué primeras victorias ya celebraron (una sola vez).
class OnboardingService {
  static const String tourSeenKey = 'cpmx_onboarding_tour_seen';
  static const String _firstStepsDismissedPrefix =
      'cpmx_first_steps_dismissed_';
  static const String _inviteSentPrefix = 'cpmx_invite_sent_';
  static const String _firstExpensePrefix = 'cpmx_victory_first_expense_';
  static const String _firstEventPrefix = 'cpmx_victory_first_event_';
  static const String _firstStepsVictoryPrefix =
      'cpmx_victory_first_steps_';

  Future<SharedPreferences?> _getPrefs() async {
    // Demo: sin almacenamiento => nada se lee ni se escribe en banderas reales.
    if (DemoMode.instance.active) return null;
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('[OnboardingService] SharedPreferences no disponible: $e');
      return null;
    }
  }

  String _scope(String? id) =>
      (id == null || id.trim().isEmpty) ? 'default' : id.trim();

  // ── Tour de bienvenida ─────────────────────────────────────────────────

  Future<bool> hasSeenTour() async {
    final prefs = await _getPrefs();
    return prefs?.getBool(tourSeenKey) ?? false;
  }

  Future<void> markTourSeen() async {
    final prefs = await _getPrefs();
    await prefs?.setBool(tourSeenKey, true);
  }

  @visibleForTesting
  Future<void> resetTourSeen() async {
    final prefs = await _getPrefs();
    await prefs?.remove(tourSeenKey);
  }

  // ── Checklist «Primeros pasos» cerrable ────────────────────────────────

  String _dismissedKey(String? userId) =>
      '$_firstStepsDismissedPrefix${_scope(userId)}';

  Future<bool> isFirstStepsDismissed({String? userId}) async {
    final prefs = await _getPrefs();
    return prefs?.getBool(_dismissedKey(userId)) ?? false;
  }

  Future<void> setFirstStepsDismissed(bool dismissed, {String? userId}) async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    if (dismissed) {
      await prefs.setBool(_dismissedKey(userId), true);
    } else {
      await prefs.remove(_dismissedKey(userId));
    }
  }

  // ── Invitación enviada ─────────────────────────────────────────────────

  Future<bool> isInviteSent({required String? familyId}) async {
    if (familyId == null || familyId.trim().isEmpty) return false;
    final prefs = await _getPrefs();
    return prefs?.getBool('$_inviteSentPrefix${familyId.trim()}') ?? false;
  }

  Future<void> markInviteSent({required String? familyId}) async {
    if (familyId == null || familyId.trim().isEmpty) return;
    final prefs = await _getPrefs();
    await prefs?.setBool('$_inviteSentPrefix${familyId.trim()}', true);
  }

  // ── Coach marks de primera visita (Fase B) ─────────────────────────────
  // Secciones: calendar, expenses, messages, ai. Una vez visto, no se repite.

  static const String _coachPrefix = 'cpmx_coach_seen_';

  Future<bool> hasSeenCoach(String section) =>
      _hasFlag('$_coachPrefix$section');

  Future<void> markCoachSeen(String section) async {
    final prefs = await _getPrefs();
    await prefs?.setBool('$_coachPrefix$section', true);
  }

  // ── Primeras victorias (una sola vez) ──────────────────────────────────

  Future<bool> _consumeOnce(String key) async {
    final prefs = await _getPrefs();
    if (prefs == null) return false;
    if (prefs.getBool(key) == true) return false;
    await prefs.setBool(key, true);
    return true;
  }

  Future<bool> _hasFlag(String key) async {
    final prefs = await _getPrefs();
    return prefs?.getBool(key) ?? false;
  }

  Future<bool> hasCelebratedFirstExpense({String? familyId}) =>
      _hasFlag('$_firstExpensePrefix${_scope(familyId)}');

  Future<bool> consumeFirstExpenseCelebration({String? familyId}) =>
      _consumeOnce('$_firstExpensePrefix${_scope(familyId)}');

  Future<bool> hasCelebratedFirstEvent({String? familyId}) =>
      _hasFlag('$_firstEventPrefix${_scope(familyId)}');

  Future<bool> consumeFirstEventCelebration({String? familyId}) =>
      _consumeOnce('$_firstEventPrefix${_scope(familyId)}');

  Future<bool> hasCelebratedFirstSteps({String? userId, String? familyId}) =>
      _hasFlag('$_firstStepsVictoryPrefix${_scope(userId)}_${_scope(familyId)}');

  Future<bool> consumeFirstStepsCelebration({
    String? userId,
    String? familyId,
  }) => _consumeOnce(
    '$_firstStepsVictoryPrefix${_scope(userId)}_${_scope(familyId)}',
  );
}

final onboardingService = OnboardingService();

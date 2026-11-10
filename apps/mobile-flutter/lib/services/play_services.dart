import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analytics_service.dart';

/// Servicio de utilidades nativas de Google Play Developer Core a costo $0.00.
/// Proporciona In-App Updates flexibles y solicitudes de In-App Review tras hitos satisfactorios.
class PlayServices {
  static final PlayServices _instance = PlayServices._internal();
  factory PlayServices() => _instance;
  PlayServices._internal();

  final InAppReview _inAppReview = InAppReview.instance;

  static const String _keyMilestonesCount = 'play_services_milestones_count';
  static const String _keyLastReviewTimestamp = 'play_services_last_review_ts';
  static const int _requiredMilestones = 2;
  static const int _cooldownDays = 45;

  /// Verifica si hay una actualización disponible en Google Play Store de manera no intrusiva (Flexible).
  Future<void> checkForFlexibleUpdate() async {
    // In-App Update solo es compatible en Android
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        debugPrint('[PlayServices] Nueva versión disponible en Play Store: ${info.availableVersionCode}');
        if (info.flexibleUpdateAllowed) {
          await InAppUpdate.startFlexibleUpdate();
          await InAppUpdate.completeFlexibleUpdate();
          debugPrint('[PlayServices] Actualización flexible completada.');
        }
      }
    } catch (e) {
      debugPrint('[PlayServices] Comprobación de actualización omitida o no requerida: $e');
    }
  }

  /// Registra un hito de satisfacción del usuario y evalúa si corresponde solicitar una reseña in-app.
  /// Requiere haber completado al menos 2 hitos de alto valor y un período de enfriamiento de 45 días.
  Future<void> recordMilestoneAndRequestReview(String triggerName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentMilestones = (prefs.getInt(_keyMilestonesCount) ?? 0) + 1;
      await prefs.setInt(_keyMilestonesCount, currentMilestones);

      final lastTimestamp = prefs.getInt(_keyLastReviewTimestamp) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      final daysSinceLastReview = (now - lastTimestamp) / (1000 * 60 * 60 * 24);

      debugPrint('[PlayServices] Hito registrado: "$triggerName" (Total: $currentMilestones, Días desde última: ${daysSinceLastReview.toStringAsFixed(1)})');

      if (currentMilestones >= _requiredMilestones && daysSinceLastReview >= _cooldownDays) {
        if (await _inAppReview.isAvailable()) {
          await prefs.setInt(_keyLastReviewTimestamp, now);
          await _inAppReview.requestReview();
          await analyticsService.logInAppReviewRequested(trigger: triggerName);
          debugPrint('[PlayServices] Diálogo de In-App Review presentado con éxito tras hito "$triggerName".');
        }
      }
    } catch (e) {
      debugPrint('[PlayServices] Solicitud de In-App Review omitida: $e');
    }
  }

  /// Método retrocompatible
  Future<void> requestReviewIfAppropriate() async {
    await recordMilestoneAndRequestReview('manual_appropriate');
  }
}

final playServices = PlayServices();

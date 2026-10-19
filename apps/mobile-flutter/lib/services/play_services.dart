import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:in_app_update/in_app_update.dart';

/// Servicio de utilidades nativas de Google Play Developer Core a costo $0.00.
/// Proporciona In-App Updates flexibles y solicitudes de In-App Review tras hitos satisfactorios.
class PlayServices {
  static final PlayServices _instance = PlayServices._internal();
  factory PlayServices() => _instance;
  PlayServices._internal();

  final InAppReview _inAppReview = InAppReview.instance;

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
      // No interrumpir la experiencia de usuario si falla la comprobación
      debugPrint('[PlayServices] Comprobación de actualización omitida o no requerida: $e');
    }
  }

  /// Solicita una reseña oficial de Google Play Store dentro de la app sin redirigir al usuario.
  /// Debe llamarse solo tras un hito positivo (ej. vinculación familiar exitosa o acuerdo pactado).
  Future<void> requestReviewIfAppropriate() async {
    try {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
        debugPrint('[PlayServices] Modal de In-App Review presentado con éxito.');
      }
    } catch (e) {
      debugPrint('[PlayServices] Solicitud de In-App Review no presentada: $e');
    }
  }
}

final playServices = PlayServices();

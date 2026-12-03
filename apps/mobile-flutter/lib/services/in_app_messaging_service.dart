import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_in_app_messaging/firebase_in_app_messaging.dart';
import 'package:flutter/foundation.dart';

/// Servicio de Firebase In-App Messaging listo para recibir campañas configuradas en consola.
class InAppMessagingService {
  static final InAppMessagingService _instance =
      InAppMessagingService._internal();
  factory InAppMessagingService() => _instance;
  InAppMessagingService._internal();

  FirebaseInAppMessaging? _fiam;

  /// Retorna la instancia de FirebaseInAppMessaging de forma lazy y tolerante a fallos.
  FirebaseInAppMessaging? get instance {
    try {
      if (Firebase.apps.isEmpty) return null;
      _fiam ??= FirebaseInAppMessaging.instance;
      return _fiam;
    } catch (_) {
      return null;
    }
  }

  /// Habilita la recepción de campañas de In-App Messaging sin bloquear el arranque.
  Future<void> init() async {
    try {
      final inst = instance;
      if (inst == null) {
        debugPrint(
          '[InAppMessaging] Firebase no inicializado; servicio omitido',
        );
        return;
      }
      await inst.setAutomaticDataCollectionEnabled(true);
      await inst.setMessagesSuppressed(false);
      debugPrint('[InAppMessaging] Listo para campañas de consola');
    } catch (e) {
      debugPrint('[InAppMessaging] Error en inicialización: $e');
    }
  }
}

final inAppMessagingService = InAppMessagingService();

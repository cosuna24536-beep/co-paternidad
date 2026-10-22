import 'package:flutter/services.dart';

/// Servicio centralizado de respuesta háptica táctil para CoParenting MX.
class AppHaptics {
  /// Feedback sutil para toques de botones estándar, navegación de pestañas o chips.
  static void light() {
    HapticFeedback.lightImpact();
  }

  /// Feedback de confirmación para acciones intermedias: alternar filtros, checkboxes o switches.
  static void selection() {
    HapticFeedback.selectionClick();
  }

  /// Feedback medio para guardar cambios, registrar un evento o añadir un gasto.
  static void medium() {
    HapticFeedback.mediumImpact();
  }

  /// Feedback marcado para completar acuerdos, saldar cuentas o enviar solicitudes formales.
  static void success() {
    HapticFeedback.heavyImpact();
  }

  /// Feedback para errores, advertencias o cancelaciones.
  static void warning() {
    HapticFeedback.vibrate();
  }
}

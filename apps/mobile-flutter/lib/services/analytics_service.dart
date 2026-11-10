import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

/// Servicio centralizado de analítica para medición de embudos y retención
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? _analytics;

  /// Retorna la instancia de FirebaseAnalytics de forma no bloqueante/tolerante a fallos
  FirebaseAnalytics? get instance {
    try {
      _analytics ??= FirebaseAnalytics.instance;
      return _analytics;
    } catch (_) {
      return null;
    }
  }

  /// Observador de navegación para MaterialApp
  NavigatorObserver? get observer {
    final inst = instance;
    if (inst == null) return null;
    try {
      return FirebaseAnalyticsObserver(analytics: inst);
    } catch (_) {
      return null;
    }
  }

  /// Registra el inicio de sesión del usuario
  Future<void> logLogin({required String method}) async {
    try {
      await instance?.logLogin(loginMethod: method);
    } catch (e) {
      debugPrint('[Analytics] Error logLogin: $e');
    }
  }

  /// Registra el registro de una cuenta nueva
  Future<void> logSignUp({required String method}) async {
    try {
      await instance?.logSignUp(signUpMethod: method);
    } catch (e) {
      debugPrint('[Analytics] Error logSignUp: $e');
    }
  }

  /// Registra cuando se crea una familia
  Future<void> logFamilyCreated() async {
    try {
      await instance?.logEvent(name: 'family_created');
    } catch (e) {
      debugPrint('[Analytics] Error logFamilyCreated: $e');
    }
  }

  /// Registra cuando se agrega un hijo al perfil
  Future<void> logChildAdded() async {
    try {
      await instance?.logEvent(name: 'child_added');
    } catch (e) {
      debugPrint('[Analytics] Error logChildAdded: $e');
    }
  }

  /// Registra el alta de un gasto compartido
  Future<void> logExpenseCreated({required double amountMXN}) async {
    try {
      await instance?.logEvent(
        name: 'expense_created',
        parameters: {
          'value': amountMXN,
          'currency': 'MXN',
        },
      );
    } catch (e) {
      debugPrint('[Analytics] Error logExpenseCreated: $e');
    }
  }

  /// Registra la liquidación de un gasto
  Future<void> logExpenseSettled({required double amountMXN}) async {
    try {
      await instance?.logEvent(
        name: 'expense_settled',
        parameters: {
          'value': amountMXN,
          'currency': 'MXN',
        },
      );
    } catch (e) {
      debugPrint('[Analytics] Error logExpenseSettled: $e');
    }
  }

  /// Registra un check-in de entrega o recogida de custodia
  Future<void> logCustodyCheckin({required bool onTime}) async {
    try {
      await instance?.logEvent(
        name: 'custody_checkin',
        parameters: {
          'on_time': onTime ? 1 : 0,
        },
      );
    } catch (e) {
      debugPrint('[Analytics] Error logCustodyCheckin: $e');
    }
  }

  /// Registra una solicitud de cambio/swap de turno
  Future<void> logCustodySwapRequested() async {
    try {
      await instance?.logEvent(name: 'custody_swap_requested');
    } catch (e) {
      debugPrint('[Analytics] Error logCustodySwapRequested: $e');
    }
  }

  /// Registra la aceptación de un swap de custodia
  Future<void> logCustodySwapAccepted() async {
    try {
      await instance?.logEvent(name: 'custody_swap_accepted');
    } catch (e) {
      debugPrint('[Analytics] Error logCustodySwapAccepted: $e');
    }
  }

  /// Registra la exportación de un reporte pericial en PDF
  Future<void> logPdfExported({required String reportType}) async {
    try {
      await instance?.logEvent(
        name: 'pdf_exported',
        parameters: {
          'report_type': reportType,
        },
      );
    } catch (e) {
      debugPrint('[Analytics] Error logPdfExported: $e');
    }
  }

  /// Registra el uso del mediador BIFF IA para desescalar un mensaje
  Future<void> logBiffAiPolished() async {
    try {
      await instance?.logEvent(name: 'biff_ai_polished');
    } catch (e) {
      debugPrint('[Analytics] Error logBiffAiPolished: $e');
    }
  }

  /// Registra cuando se solicita una reseña in-app
  Future<void> logInAppReviewRequested({required String trigger}) async {
    try {
      await instance?.logEvent(
        name: 'in_app_review_requested',
        parameters: {
          'trigger': trigger,
        },
      );
    } catch (e) {
      debugPrint('[Analytics] Error logInAppReviewRequested: $e');
    }
  }
}

final analyticsService = AnalyticsService();

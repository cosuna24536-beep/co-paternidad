import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';

/// Servicio de Firebase Performance Monitoring (recolección automática y traza única).
class PerformanceService {
  static final PerformanceService _instance = PerformanceService._internal();
  factory PerformanceService() => _instance;
  PerformanceService._internal();

  FirebasePerformance? _performance;

  /// Retorna la instancia de FirebasePerformance de forma lazy y tolerante a fallos.
  FirebasePerformance? get instance {
    try {
      if (Firebase.apps.isEmpty) return null;
      _performance ??= FirebasePerformance.instance;
      return _performance;
    } catch (_) {
      return null;
    }
  }

  /// Activa la recolección automática de métricas de rendimiento sin bloquear el arranque.
  Future<void> init() async {
    try {
      final inst = instance;
      if (inst == null) {
        debugPrint(
          '[Performance] Firebase no inicializado; recolección omitida',
        );
        return;
      }
      await inst.setPerformanceCollectionEnabled(true);
      debugPrint('[Performance] Recolección automática habilitada');
    } catch (e) {
      debugPrint('[Performance] Error en inicialización: $e');
    }
  }

  /// Inicia una traza manual tolerante a fallos; retorna null si no hay Firebase activo.
  Future<Trace?> startTrace(String name) async {
    try {
      final inst = instance;
      if (inst == null) return null;
      final trace = inst.newTrace(name);
      await trace.start();
      return trace;
    } catch (e) {
      debugPrint('[Performance] Error iniciando traza $name: $e');
      return null;
    }
  }

  /// Detiene una traza manual previa sin propagar excepciones.
  Future<void> stopTrace(Trace? trace) async {
    if (trace == null) return;
    try {
      await trace.stop();
    } catch (e) {
      debugPrint('[Performance] Error deteniendo traza: $e');
    }
  }
}

final performanceService = PerformanceService();

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Logotipo vectorial oficial de CoParenting.
///
/// Reproduce con fidelidad matemática exacta los vectores del SVG original:
/// - Mano izquierda azul (protección / confianza del padre).
/// - Mano derecha rosa / coral (calidez / ternura de la madre).
/// - Silueta central del menor resguardado por ambas manos.
/// - Gradientes oficiales y sombra suave difusa (softGlow).
class CoParentingLogo extends StatelessWidget {
  const CoParentingLogo({
    super.key,
    this.size = 180,
    this.showGlow = true,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CoParentingLogoPainter(
          childProgress: 1.0,
          leftHandProgress: 1.0,
          rightHandProgress: 1.0,
          heartbeatScale: 1.0,
          showGlow: showGlow,
        ),
      ),
    );
  }
}

/// Logotipo animado con la coreografía "Abrazo Protector Secuencial".
///
/// Fases de la animación:
/// 1. Emerge la silueta del niño en el centro con suave elevación y escala.
/// 2. Entran las manos azul y rosa desde ambos lados envolviendo al menor
///    hasta formar el corazón protector completo.
/// 3. Pulso orgánico de doble latido sincronizado con el heartbeat nativo.
class CoParentingAnimatedLogo extends StatelessWidget {
  const CoParentingAnimatedLogo({
    super.key,
    required this.animation,
    this.size = 180,
    this.showGlow = true,
  });

  /// Animación base normalizada de 0.0 a 1.0 (típicamente ligada al AnimationController del splash).
  final Animation<double> animation;
  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;

        // Fase 1: Silueta del menor emerge de 0.0 a 0.36
        final childProgress = Interval(
          0.0,
          0.36,
          curve: Curves.easeOutBack,
        ).transform(t);

        // Fase 2a: Mano Azul (izquierda) entra de 0.18 a 0.54
        final leftHandProgress = Interval(
          0.18,
          0.54,
          curve: Curves.easeOutCubic,
        ).transform(t);

        // Fase 2b: Mano Rosa (derecha) entra de 0.22 a 0.58
        final rightHandProgress = Interval(
          0.22,
          0.58,
          curve: Curves.easeOutCubic,
        ).transform(t);

        // Fase 3: Doble latido cardíaco (lub-dub) sincronizado con el sonido nativo (1400ms / 2200ms ≈ 0.63)
        // Intervalo 0.61 a 0.85
        double heartbeat = 1.0;
        if (t >= 0.61 && t < 0.73) {
          // Primer latido: fuerte (lub)
          final localT = (t - 0.61) / 0.12;
          heartbeat = 1.0 + (0.065 * math.sin(localT * math.pi));
        } else if (t >= 0.73 && t < 0.85) {
          // Segundo latido: suave (dub)
          final localT = (t - 0.73) / 0.12;
          heartbeat = 1.0 + (0.038 * math.sin(localT * math.pi));
        }

        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CoParentingLogoPainter(
              childProgress: childProgress,
              leftHandProgress: leftHandProgress,
              rightHandProgress: rightHandProgress,
              heartbeatScale: heartbeat,
              showGlow: showGlow,
            ),
          ),
        );
      },
    );
  }
}

class _CoParentingLogoPainter extends CustomPainter {
  _CoParentingLogoPainter({
    required this.childProgress,
    required this.leftHandProgress,
    required this.rightHandProgress,
    required this.heartbeatScale,
    required this.showGlow,
  });

  final double childProgress;
  final double leftHandProgress;
  final double rightHandProgress;
  final double heartbeatScale;
  final bool showGlow;

  // Bounding box intrínseco del corazón vectorial en el viewBox 512x512
  // X: ~82 a ~430, Y: ~92 a ~382. Centro del corazón: (256, 237).
  static const Rect _heartBounds = Rect.fromLTRB(80, 90, 432, 384);
  static const Offset _heartCenter = Offset(256, 237);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    canvas.save();

    // 1. Escalar y centrar el arte vectorial dentro del tamaño disponible
    final double scaleX = size.width / _heartBounds.width;
    final double scaleY = size.height / _heartBounds.height;
    final double scale = math.min(scaleX, scaleY);

    final double targetWidth = _heartBounds.width * scale;
    final double targetHeight = _heartBounds.height * scale;
    final double offsetX = (size.width - targetWidth) / 2 - (_heartBounds.left * scale);
    final double offsetY = (size.height - targetHeight) / 2 - (_heartBounds.top * scale);

    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, scale);

    // 2. Aplicar latido global centrado en el corazón
    if (heartbeatScale != 1.0) {
      canvas.translate(_heartCenter.dx, _heartCenter.dy);
      canvas.scale(heartbeatScale, heartbeatScale);
      canvas.translate(-_heartCenter.dx, -_heartCenter.dy);
    }

    // 3. Sombra difusa suave (softGlow del SVG: dy: 8, stdDeviation: 12, #3b82f6 @ 0.12)
    if (showGlow && (leftHandProgress > 0.1 || rightHandProgress > 0.1)) {
      final double glowAlpha = math.max(leftHandProgress, rightHandProgress);
      final shadowPaint = Paint()
        ..color = const Color(0xFF3B82F6).withValues(alpha: 0.14 * glowAlpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);

      canvas.save();
      canvas.translate(0, 8);
      if (leftHandProgress > 0.05) {
        canvas.drawPath(_leftHandPath, shadowPaint);
      }
      if (rightHandProgress > 0.05) {
        canvas.drawPath(_rightHandPath, shadowPaint);
      }
      canvas.restore();
    }

    // 4. Dibujar Silueta Central del Menor (Fase 1)
    if (childProgress > 0.01) {
      canvas.save();
      // Escala y opacidad del menor con pivote en su centro (256, 250)
      const childCenter = Offset(256, 250);
      final double childScale = 0.72 + (0.28 * childProgress);
      canvas.translate(childCenter.dx, childCenter.dy);
      canvas.scale(childScale, childScale);
      canvas.translate(-childCenter.dx, -childCenter.dy);

      final childPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFDBEAFE),
            Color(0xFFE0E7FF),
            Color(0xFFFCE7F3),
          ],
          stops: [0.0, 0.50, 1.0],
        ).createShader(const Rect.fromLTRB(216, 175, 296, 310))
        ..color = Colors.white.withValues(alpha: childProgress.clamp(0.0, 1.0));

      canvas.drawPath(_childPath, childPaint);
      canvas.restore();
    }

    // 5. Dibujar Mano Izquierda (Padre / Azul - Fase 2a)
    if (leftHandProgress > 0.01) {
      canvas.save();
      // Entrada con suave traslación lateral y rotación de abrazo hacia el menor
      final double dx = -32.0 * (1.0 - leftHandProgress);
      final double rot = -0.05 * (1.0 - leftHandProgress);
      const pivot = Offset(256, 380);

      canvas.translate(pivot.dx + dx, pivot.dy);
      canvas.rotate(rot);
      canvas.translate(-pivot.dx, -pivot.dy);

      final leftPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF93C5FD),
            Color(0xFF60A5FA),
            Color(0xFF2563EB),
          ],
          stops: [0.0, 0.50, 1.0],
        ).createShader(const Rect.fromLTRB(85, 95, 256, 380))
        ..color = Colors.white.withValues(alpha: leftHandProgress.clamp(0.0, 1.0));

      canvas.drawPath(_leftHandPath, leftPaint);
      canvas.restore();
    }

    // 6. Dibujar Mano Derecha (Madre / Rosa - Fase 2b)
    if (rightHandProgress > 0.01) {
      canvas.save();
      // Entrada con suave traslación lateral y rotación de abrazo hacia el menor
      final double dx = 32.0 * (1.0 - rightHandProgress);
      final double rot = 0.05 * (1.0 - rightHandProgress);
      const pivot = Offset(256, 380);

      canvas.translate(pivot.dx + dx, pivot.dy);
      canvas.rotate(rot);
      canvas.translate(-pivot.dx, -pivot.dy);

      final rightPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFFBCFE8),
            Color(0xFFF472B6),
            Color(0xFFEC4899),
          ],
          stops: [0.0, 0.50, 1.0],
        ).createShader(const Rect.fromLTRB(256, 95, 427, 380))
        ..color = Colors.white.withValues(alpha: rightHandProgress.clamp(0.0, 1.0));

      canvas.drawPath(_rightHandPath, rightPaint);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoParentingLogoPainter oldDelegate) {
    return oldDelegate.childProgress != childProgress ||
        oldDelegate.leftHandProgress != leftHandProgress ||
        oldDelegate.rightHandProgress != rightHandProgress ||
        oldDelegate.heartbeatScale != heartbeatScale ||
        oldDelegate.showGlow != showGlow;
  }

  // --- PATHS VECTORIALES EXACTOS DEL SVG OFICIAL ---

  static final Path _leftHandPath = Path()
    ..moveTo(256, 150)
    ..cubicTo(235, 115, 195, 90, 155, 95)
    ..cubicTo(110, 100, 80, 140, 85, 188)
    ..cubicTo(90, 240, 135, 305, 256, 380)
    ..cubicTo(252, 350, 220, 310, 195, 280)
    ..cubicTo(160, 240, 145, 200, 150, 175)
    ..cubicTo(155, 150, 180, 140, 200, 150)
    ..cubicTo(225, 162, 245, 190, 256, 220)
    ..close();

  static final Path _rightHandPath = Path()
    ..moveTo(256, 150)
    ..cubicTo(277, 115, 317, 90, 357, 95)
    ..cubicTo(402, 100, 432, 140, 427, 188)
    ..cubicTo(422, 240, 377, 305, 256, 380)
    ..cubicTo(260, 350, 292, 310, 317, 280)
    ..cubicTo(352, 240, 367, 200, 362, 175)
    ..cubicTo(357, 150, 332, 140, 312, 150)
    ..cubicTo(287, 162, 267, 190, 256, 220)
    ..close();

  static final Path _childPath = Path()
    // Cabeza del menor (círculo en cx=256, cy=205, radio=30)
    ..addOval(Rect.fromCircle(center: const Offset(256, 205), radius: 30))
    // Torso / Hombros
    ..moveTo(224, 245)
    ..cubicTo(224, 235, 238, 230, 256, 230)
    ..cubicTo(274, 230, 288, 235, 288, 245)
    ..lineTo(296, 290)
    ..cubicTo(275, 310, 237, 310, 216, 290)
    ..close();
}

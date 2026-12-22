import 'package:flutter/material.dart';

import '../models/biff_analyzer.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Posicion 0 (tenso) a 1 (calmado) de la aguja segun tono e intensidad.
double toneNeedlePosition(ToneLabel tone, ToneIntensity intensity) {
  final base = switch (tone) {
    ToneLabel.confrontativo => 0.10,
    ToneLabel.tenso => 0.35,
    ToneLabel.neutral => 0.65,
    ToneLabel.colaborativo => 0.90,
  };
  final nudge = (intensity.index - 1) * 0.05;
  final negative = tone == ToneLabel.confrontativo || tone == ToneLabel.tenso;
  return (base + (negative ? -nudge : nudge)).clamp(0.04, 0.96);
}

/// Medidor sobrio de tono: pista fina con una aguja que se desliza suave al
/// cambiar el analisis (en vez de saltar). Decorativo: el chip de texto vecino
/// ya comunica el tono, por eso no expone semantica propia.
class ToneNeedle extends StatelessWidget {
  final double position;
  final double width;

  const ToneNeedle({super.key, required this.position, this.width = 64});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final off = AppMotion.reduced(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: 16,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: position.clamp(0.0, 1.0)),
          duration: off ? Duration.zero : const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, p, _) => Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: palette.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Positioned(
                left: (width - 4) * p,
                child: Container(
                  key: const ValueKey('tone_needle_marker'),
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

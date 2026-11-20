import '../theme/app_theme.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Logotipo oficial original de CoParenting.
///
/// Utiliza el activo de alta resolución oficial intacto [assets/images/app_icon_source.png]
/// (1024x1024 RGBA con transparencia alfa).
class CoParentingLogo extends StatelessWidget {
  const CoParentingLogo({
    super.key,
    this.size = 180,
    this.showGlow = false,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showGlow)
            Container(
              width: size * 0.9,
              height: size * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [
                    Color(0x3360A5FA),
                    Color(0x22F472B6),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          Image.asset(
            'assets/images/app_icon_source.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }
}

/// Logotipo original animado con halo de luz ambiental y doble latido sincronizado.
///
/// Conserva el 100% de la identidad gráfica original de CoParenting:
/// 1. Emerge suavemente con fade-in y escala fluida.
/// 2. Halo de luz ambiental dual (azul y rosa) respirando en el fondo.
/// 3. Doble latido orgánico (lub-dub) sincronizado exactamente con el sonido nativo
///    a los ~1400ms.
class CoParentingAnimatedLogo extends StatelessWidget {
  const CoParentingAnimatedLogo({
    super.key,
    required this.animation,
    this.size = 180,
  });

  final Animation<double> animation;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;

        // Fase 1: Entrada suave del logo (0.0 a 0.38)
        final opacity = Interval(
          0.0,
          0.30,
          curve: Curves.easeOut,
        ).transform(t);

        final entryScale = Interval(
          0.0,
          0.40,
          curve: Curves.easeOutBack,
        ).transform(t);
        final baseScale = 0.78 + (0.22 * entryScale);

        // Fase 2: Halo de luz ambiental (intensidad respira y pulsa)
        final glowOpacity = Interval(
          0.15,
          0.50,
          curve: Curves.easeInOut,
        ).transform(t);

        // Fase 3: Doble latido orgánico (lub-dub) sincronizado con el sonido nativo (1400ms / 2200ms ≈ 0.63)
        // Intervalo 0.60 a 0.86
        double heartbeatScale = 1.0;
        double heartbeatGlow = 1.0;

        if (t >= 0.60 && t < 0.72) {
          // Primer latido: fuerte (lub)
          final localT = (t - 0.60) / 0.12;
          final pulse = math.sin(localT * math.pi);
          heartbeatScale = 1.0 + (0.07 * pulse);
          heartbeatGlow = 1.0 + (0.45 * pulse);
        } else if (t >= 0.72 && t < 0.84) {
          // Segundo latido: suave (dub)
          final localT = (t - 0.72) / 0.12;
          final pulse = math.sin(localT * math.pi);
          heartbeatScale = 1.0 + (0.04 * pulse);
          heartbeatGlow = 1.0 + (0.25 * pulse);
        }

        final currentScale = baseScale * heartbeatScale;

        return SizedBox(
          width: size,
          height: size,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: currentScale,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Halo de luz ambiental dual (Azul y Rosa)
                  Container(
                    width: size * 1.15,
                    height: size * 1.15,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppTheme.primaryDark.withValues(
                            alpha: (0.32 * glowOpacity * heartbeatGlow).clamp(0.0, 0.6),
                          ),
                          const Color(0xFFF472B6).withValues(
                            alpha: (0.24 * glowOpacity * heartbeatGlow).clamp(0.0, 0.5),
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.58, 1.0],
                      ),
                    ),
                  ),

                  // Isotipo Oficial Original de Alta Resolución
                  Image.asset(
                    'assets/images/app_icon_source.png',
                    width: size,
                    height: size,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

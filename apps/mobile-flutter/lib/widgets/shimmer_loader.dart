import '../theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Contenedor de efecto Shimmer con gradiente animado para cargas elegantes.
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerEffect({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reducir movimiento: esqueleto estatico, sin pulso ni barrido.
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? AppTheme.surfaceDark : AppTheme.outlineLight;
    final highlightColor = isDark
        ? AppTheme.outlineDark
        : AppTheme.backgroundLight;
    if (_reduceMotion) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [
                _controller.value - 0.3,
                _controller.value,
                _controller.value + 0.3,
              ],
              colors: [baseColor, highlightColor, baseColor],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Elemento bloque de esqueleto con bordes redondeados.
class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.outlineLight,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Tarjeta esqueleto para representar ítems de listas (gastos, eventos, diario).
class ShimmerListCard extends StatelessWidget {
  const ShimmerListCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark.withAlpha(120) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          ),
        ),
        child: ShimmerEffect(
          child: Row(
            children: [
              const ShimmerBox(width: 44, height: 44, borderRadius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBox(width: 140, height: 14, borderRadius: 12),
                    SizedBox(height: 8),
                    ShimmerBox(width: 90, height: 12, borderRadius: 12),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const ShimmerBox(width: 55, height: 18, borderRadius: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anuncio unico «Cargando…» para lectores de pantalla; el esqueleto que
/// envuelve queda fuera del arbol semantico (decorativo).
class LoadingAnnouncement extends StatelessWidget {
  final Widget child;
  final String label;
  const LoadingAnnouncement({
    super.key,
    required this.child,
    this.label = 'Cargando…',
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: label,
      child: ExcludeSemantics(child: child),
    );
  }
}

/// Esqueleto de conversacion: burbujas alternadas con la forma final del chat.
class ShimmerBubbleList extends StatelessWidget {
  final int count;
  const ShimmerBubbleList({super.key, this.count = 5});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LoadingAnnouncement(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: count,
        itemBuilder: (_, i) {
          final mine = i.isOdd;
          return Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              key: const Key('shimmer-bubble'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.surfaceDark.withAlpha(120)
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: ShimmerEffect(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(
                      width: i % 3 == 0 ? 200 : 150,
                      height: 14,
                      borderRadius: 12,
                    ),
                    const SizedBox(height: 8),
                    const ShimmerBox(width: 60, height: 10, borderRadius: 12),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Lista de tarjetas esqueleto para pantallas completas en carga.
class ShimmerList extends StatelessWidget {
  final int count;
  final EdgeInsetsGeometry padding;
  const ShimmerList({
    super.key,
    this.count = 5,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return LoadingAnnouncement(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        children: List.generate(count, (_) => const ShimmerListCard()),
      ),
    );
  }
}

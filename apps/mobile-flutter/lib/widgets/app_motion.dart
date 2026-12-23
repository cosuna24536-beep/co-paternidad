import 'package:flutter/material.dart';

/// Constantes y utilidades de motion compartidas. Respeta "reducir movimiento".
class AppMotion {
  AppMotion._();

  static const Duration micro = Duration(milliseconds: 120);
  static const Duration screen = Duration(milliseconds: 320);
  static const Duration shared = Duration(milliseconds: 360);
  static const Duration reducedFade = Duration(milliseconds: 100);

  static const Duration press = micro;
  static const Duration release = Duration(milliseconds: 280);
  static const Duration navSlide = screen;
  static const Duration entry = shared;
  static const Duration entryStep = Duration(milliseconds: 60);

  /// Rebote suave tipo resorte al soltar.
  static const Curve spring = Curves.easeOutBack;
  static const Curve easeOutSoft = Cubic(0.16, 1.0, 0.3, 1.0);
  static const Curve easeEmphatic = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Entrada y salida de elementos emergentes (hojas, banners, tarjetas,
  /// avisos): la salida es siempre mas rapida que la entrada.
  static const Duration popIn = Duration(milliseconds: 280);
  static const Duration popOut = Duration(milliseconds: 150);

  /// Estilo de animacion para hojas inferiores: sale mas rapido de lo que
  /// entra; sin animacion con "reducir movimiento".
  static AnimationStyle sheetStyle(BuildContext context) => reduced(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: popIn,
          reverseDuration: popOut,
          curve: easeOutSoft,
          reverseCurve: Curves.easeIn,
        );

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration durationOf(BuildContext context, Duration normal) =>
      reduced(context) ? reducedFade : normal;
}

/// Entrada escalonada: fundido + subida leve. [index] define el retraso.
/// Con "reducir movimiento" se muestra al instante, sin desplazamiento.
class StaggeredEntry extends StatefulWidget {
  final int index;
  final Widget child;
  final double offset;

  const StaggeredEntry({
    super.key,
    required this.index,
    required this.child,
    this.offset = 14,
  });

  @override
  State<StaggeredEntry> createState() => _StaggeredEntryState();
}

class _StaggeredEntryState extends State<StaggeredEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final step = widget.index.clamp(0, 8);
    final delayMs = AppMotion.entryStep.inMilliseconds * step;
    final totalMs = delayMs + AppMotion.entry.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(delayMs / totalMs, 1.0, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offset),
            child: child,
          ),
        );
      },
    );
  }
}

/// Escala + opacidad al presionar con rebote al soltar, sin competir con los
/// gestos del hijo (usa Listener, no entra al arbitraje de gestos).
class PressFeedback extends StatefulWidget {
  final Widget child;
  final double scaleDown;

  const PressFeedback({super.key, required this.child, this.scaleDown = 0.97});

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    final active = _down && !off;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: active ? widget.scaleDown : 1.0,
        duration: off
            ? Duration.zero
            : (_down ? AppMotion.press : AppMotion.release),
        curve: _down ? Curves.easeOutCubic : AppMotion.spring,
        child: AnimatedOpacity(
          opacity: active ? 0.9 : 1.0,
          duration: off ? Duration.zero : AppMotion.press,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Envuelve cada hijo (salvo espaciadores) en [StaggeredEntry] con índice creciente.
List<Widget> staggerAll(List<Widget> children, {int start = 0}) {
  var i = start;
  return [
    for (final w in children)
      if (w is SizedBox) w else StaggeredEntry(index: i++, child: w),
  ];
}

/// Transicion de pagina: fundido + subida leve, 320 ms ease-out.
/// Con "reducir movimiento" solo cambia la pagina, sin animacion.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.easeEmphatic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Anillo de progreso con texto central (p. ej. "2/4"). Anima al cambiar.
class ProgressRing extends StatelessWidget {
  final double value;
  final String label;
  final double size;
  final Color color;
  final Color trackColor;

  /// Reemplaza el texto central (p. ej. un ticker). [label] sigue siendo la
  /// etiqueta semantica.
  final Widget? labelWidget;

  const ProgressRing({
    super.key,
    required this.value,
    required this.label,
    required this.color,
    required this.trackColor,
    this.size = 48,
    this.labelWidget,
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: off ? Duration.zero : const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: trackColor,
              ),
            ),
            labelWidget ??
                Text(
                  label,
                  style: TextStyle(
                    fontSize: size * 0.28,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Brillo suave que respira detras de un boton principal. Usa el color que
/// se le pase (color de marca existente), con opacidad baja. Moderado.
class AuroraGlow extends StatefulWidget {
  final Widget child;
  final Color color;
  final BorderRadius borderRadius;

  const AuroraGlow({
    super.key,
    required this.child,
    required this.color,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  State<AuroraGlow> createState() => _AuroraGlowState();
}

class _AuroraGlowState extends State<AuroraGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!AppMotion.reduced(context)) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.12 + 0.16 * t),
                blurRadius: 10 + 10 * t,
                spreadRadius: 0.5 + 1.5 * t,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}


/// Muestra u oculta [child] (null = oculto) con entrada de [AppMotion.popIn]
/// y salida mas rapida ([AppMotion.popOut]). Colapsa la altura al salir para
/// no dejar saltos de layout. Con "reducir movimiento" cambia al instante.
/// Un [child] distinto debe llevar `key` distinta para animar el reemplazo.
class AnimatedPresence extends StatelessWidget {
  final Widget? child;
  const AnimatedPresence({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return AnimatedSwitcher(
      duration: off ? Duration.zero : AppMotion.popIn,
      reverseDuration: off ? Duration.zero : AppMotion.popOut,
      switchInCurve: AppMotion.easeOutSoft,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (c, anim) => SizeTransition(
        sizeFactor: anim,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: anim, child: c),
      ),
      layoutBuilder: (current, previous) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...previous, ?current],
      ),
      child: child ?? const SizedBox.shrink(key: ValueKey('presence-none')),
    );
  }
}

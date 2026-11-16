import 'package:flutter/material.dart';

/// Constantes y utilidades de motion compartidas. Respeta "reducir movimiento".
class AppMotion {
  AppMotion._();

  static const Duration press = Duration(milliseconds: 90);
  static const Duration release = Duration(milliseconds: 280);
  static const Duration navSlide = Duration(milliseconds: 320);
  static const Duration entry = Duration(milliseconds: 380);
  static const Duration entryStep = Duration(milliseconds: 60);

  /// Rebote suave tipo resorte al soltar.
  static const Curve spring = Curves.easeOutBack;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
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
        duration: off ? Duration.zero : (_down ? AppMotion.press : AppMotion.release),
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

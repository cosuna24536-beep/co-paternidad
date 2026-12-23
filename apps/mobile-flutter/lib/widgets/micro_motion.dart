import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_motion.dart';

/// Primitivas de microinteraccion (lotes 60fps). Todas respetan
/// "reducir movimiento": sin desplazamiento ni rebote, estado final directo.

/// Palomita que se dibuja trazo a trazo. Con reducir movimiento aparece ya
/// dibujada. Semantica: decorativa (el texto vecino anuncia el estado).
class DrawnCheck extends StatelessWidget {
  final Color color;
  final double size;
  final double strokeWidth;
  final Duration duration;

  /// false = se muestra ya dibujada (p. ej. estado inicial al montar).
  final bool animate;

  const DrawnCheck({
    super.key,
    required this.color,
    this.size = 20,
    this.strokeWidth = 2.5,
    this.duration = const Duration(milliseconds: 320),
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context) || !animate;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: off ? 1 : 0, end: 1),
        duration: off ? Duration.zero : duration,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(
          size: Size.square(size),
          painter: _CheckPainter(t, color, strokeWidth),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double t;
  final Color color;
  final double strokeWidth;
  _CheckPainter(this.t, this.color, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width * 0.18, s.height * 0.54)
      ..lineTo(s.width * 0.42, s.height * 0.76)
      ..lineTo(s.width * 0.82, s.height * 0.28);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.t != t || old.color != color || old.strokeWidth != strokeWidth;
}

/// Contador tipo ticker: anima del valor anterior al nuevo. La primera
/// construccion no anima. [format] recibe el valor intermedio.
class AnimatedCounter extends StatelessWidget {
  final double value;

  /// Valor desde el que arranca la primera animacion (p. ej. el anterior
  /// cuando el widget se reconstruye tras recargar datos). null = sin animar.
  final double? from;
  final String Function(double) format;
  final TextStyle? style;
  final TextAlign? textAlign;
  final Duration duration;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.from,
    required this.format,
    this.style,
    this.textAlign,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: from, end: value),
      duration: off ? Duration.zero : duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        format(v),
        style: style,
        textAlign: textAlign,
        // El lector de pantalla recibe siempre el valor final, no el conteo.
        semanticsLabel: format(value),
      ),
    );
  }
}

/// Entrada lateral corta (desliza + funde) para un elemento nuevo en una lista.
/// Con reducir movimiento aparece directo.
class SlideInEntry extends StatelessWidget {
  final Widget child;
  final double dx;
  const SlideInEntry({super.key, required this.child, this.dx = 36});

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.shared,
      curve: AppMotion.easeOutSoft,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset((1 - t) * dx, 0),
          child: child,
        ),
      ),
    );
  }
}

/// Entrada con escala desde [alignment] (p. ej. el compositor, abajo a la
/// derecha) mas fundido. Con reducir movimiento aparece directo.
class ScaleInEntry extends StatelessWidget {
  final Widget child;
  final Alignment alignment;
  const ScaleInEntry({
    super.key,
    required this.child,
    this.alignment = Alignment.bottomRight,
  });

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.shared,
      curve: AppMotion.spring,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.82 + 0.18 * t,
          alignment: alignment,
          child: child,
        ),
      ),
    );
  }
}

/// Texto que cambia con ticker vertical (el viejo sube/baja, el nuevo entra).
/// [direction] 1 = el nuevo entra desde abajo, -1 = desde arriba.
class VerticalTickerText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int direction;
  final TextAlign textAlign;
  final Alignment alignment;

  const VerticalTickerText(
    this.text, {
    super.key,
    this.style,
    this.direction = 1,
    this.textAlign = TextAlign.start,
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return AnimatedSwitcher(
      duration: off ? AppMotion.reducedFade : const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, anim) {
        final isIncoming = child.key == ValueKey<String>(text);
        final slide = Tween<Offset>(
          begin: Offset(0, (isIncoming ? 0.6 : -0.6) * direction),
          end: Offset.zero,
        ).animate(anim);
        final fade = FadeTransition(opacity: anim, child: child);
        if (off) return fade;
        return SlideTransition(position: slide, child: fade);
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        style: style,
        textAlign: textAlign,
      ),
    );
  }
}

/// Sacudida horizontal corta cada vez que [trigger] aumenta. Con reducir
/// movimiento no se mueve (el error se comunica por color y texto).
class Shake extends StatefulWidget {
  final int trigger;
  final Widget child;
  final double amplitude;

  const Shake({
    super.key,
    required this.trigger,
    required this.child,
    this.amplitude = 8,
  });

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && !AppMotion.reduced(context)) {
      _c.forward(from: 0);
    }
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
        final t = _c.value;
        final dx = math.sin(t * math.pi * 4) * widget.amplitude * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Pop suave (1 -> [peak] -> 1) cada vez que [selected] pasa a true.
class SelectionPop extends StatefulWidget {
  final bool selected;
  final Widget child;
  final double peak;

  const SelectionPop({
    super.key,
    required this.selected,
    required this.child,
    this.peak = 1.04,
  });

  @override
  State<SelectionPop> createState() => _SelectionPopState();
}

class _SelectionPopState extends State<SelectionPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  @override
  void didUpdateWidget(SelectionPop old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected && !AppMotion.reduced(context)) {
      _c.forward(from: 0);
    }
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
        final t = Curves.easeOut.transform(_c.value);
        final s = 1 + (widget.peak - 1) * math.sin(t * math.pi);
        return Transform.scale(scale: s, child: child);
      },
    );
  }
}

/// Barra de progreso que se llena con resorte (ligero sobreimpulso visual,
/// el ancho se limita a la pista). Con reducir movimiento salta al valor.
class SpringProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;
  final double height;

  const SpringProgressBar({
    super.key,
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: value.clamp(0.0, 1.0)),
          duration: off ? Duration.zero : const Duration(milliseconds: 650),
          curve: AppMotion.spring,
          builder: (context, v, _) => Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: trackColor),
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: ColoredBox(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cambia el contenido de un mes con deslizamiento horizontal segun la
/// direccion (siguiente = entra por la derecha, anterior = por la izquierda).
/// Solo transformaciones simples (traslacion + opacidad). Con reducir
/// movimiento: fundido corto sin desplazamiento.
class MonthSlideSwitcher extends StatefulWidget {
  final DateTime month;
  final Widget child;
  const MonthSlideSwitcher({
    super.key,
    required this.month,
    required this.child,
  });

  @override
  State<MonthSlideSwitcher> createState() => _MonthSlideSwitcherState();
}

class _MonthSlideSwitcherState extends State<MonthSlideSwitcher> {
  int _dir = 1;

  @override
  void didUpdateWidget(MonthSlideSwitcher old) {
    super.didUpdateWidget(old);
    if (old.month.year != widget.month.year ||
        old.month.month != widget.month.month) {
      _dir = widget.month.isAfter(old.month) ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    final key = ValueKey<int>(widget.month.year * 12 + widget.month.month);
    // AnimatedSize: un mes de 5 filas y otro de 6 no producen un salto de altura.
    Widget sized(Widget c) => off
        ? c
        : AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: c,
          );
    return sized(
      AnimatedSwitcher(
      duration: off ? AppMotion.reducedFade : const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, anim) {
        final fade = FadeTransition(opacity: anim, child: child);
        if (off) return fade;
        final incoming = child.key == key;
        final dx = incoming ? 0.18 * _dir : -0.18 * _dir;
        return AnimatedBuilder(
          animation: anim,
          child: fade,
          builder: (context, c) => FractionalTranslation(
            translation: Offset(dx * (1 - anim.value), 0),
            child: c,
          ),
        );
      },
      child: KeyedSubtree(key: key, child: widget.child),
      ),
    );
  }
}

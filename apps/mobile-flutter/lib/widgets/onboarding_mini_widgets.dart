import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'micro_motion.dart';
import 'tone_needle.dart';
import '../models/biff_analyzer.dart';

/// Minimundos vivos del onboarding. Son solo demostracion visual: textos y
/// cifras de ejemplo fijos, sin datos reales ni red. Se animan
/// una vez al estar [active] (la lamina esta a la vista) y quedan en su estado
/// final. Con "reducir movimiento" muestran ese estado final, quieto.
class _MiniLoop extends StatefulWidget {
  final bool active;
  final Duration period;

  /// Valor de t que se muestra con reducir movimiento (estado final legible).
  static const double reducedT = 0.85;
  final Widget Function(BuildContext context, double t) builder;

  const _MiniLoop({
    required this.active,
    required this.period,
    required this.builder,
  });

  @override
  State<_MiniLoop> createState() => _MiniLoopState();
}

class _MiniLoopState extends State<_MiniLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  /// Una sola pasada que termina en el estado final legible (no hay bucle:
  /// ahorra bateria y la lamina queda quieta al terminar). Se repite al volver
  /// a la lamina.
  void _sync() {
    if (AppMotion.reduced(context) || !widget.active) {
      _c.stop();
      if (!widget.active) _c.value = 0;
      return;
    }
    if (!_c.isAnimating && _c.value == 0) {
      _c.animateTo(
        _MiniLoop.reducedT,
        duration: widget.period * _MiniLoop.reducedT,
        curve: Curves.linear,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_MiniLoop old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) {
      return widget.builder(context, _MiniLoop.reducedT);
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => widget.builder(context, _c.value),
    );
  }
}

double _seg(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

/// 1. Custodia que se marca sola: la semana se va rellenando por dias.
class MiniCustodyWidget extends StatelessWidget {
  final bool active;
  const MiniCustodyWidget({super.key, required this.active});

  static const days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Semantics(
      label:
          'Ejemplo: la custodia de la semana se reparte entre dos progenitores',
      excludeSemantics: true,
      child: _MiniLoop(
        active: active,
        period: const Duration(milliseconds: 4200),
        builder: (context, t) {
          final fill = _seg(t, 0.05, 0.6);
          final marked = (fill * days.length).floor();
          final fadeOut = 1 - _seg(t, 0.92, 1.0);
          return Opacity(
            opacity: fadeOut,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Semana de ejemplo',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w700,
                      color: p.onSurfaceVariant,
                    ),
                  ),
                  AppSpacing.v12,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < days.length; i++)
                        _DayCell(
                          key: ValueKey('mini_day_$i'),
                          label: days[i],
                          marked: i < marked,
                          mine: i < 4,
                          fresh: i == marked - 1,
                        ),
                    ],
                  ),
                  AppSpacing.v16,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Legend(color: p.primary, label: 'Tú'),
                      AppSpacing.h16,
                      _Legend(color: p.coral, label: 'Otro progenitor'),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final String label;
  final bool marked;
  final bool mine;
  final bool fresh;
  const _DayCell({
    super.key,
    required this.label,
    required this.marked,
    required this.mine,
    required this.fresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final color = mine ? p.primary : p.coral;
    return AnimatedScale(
      scale: fresh ? 1.12 : 1.0,
      duration: AppMotion.micro,
      child: Container(
        width: 30,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: marked ? color : p.surfaceMuted,
          borderRadius: AppRadius.br12,
          border: Border.all(color: marked ? color : p.outline),
        ),
        child: Text(
          label,
          style: AppTypography.sans(
            fontSize: AppTypography.caption12,
            fontWeight: FontWeight.w700,
            color: marked ? Colors.white : p.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.sans(
            fontSize: AppTypography.caption12,
            color: p.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 2. Gasto que se reparte 50/50 con barra animada.
class MiniExpenseSplitWidget extends StatelessWidget {
  final bool active;
  const MiniExpenseSplitWidget({super.key, required this.active});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Semantics(
      label: 'Ejemplo: un gasto de 1,200 pesos se reparte 50 y 50',
      excludeSemantics: true,
      child: _MiniLoop(
        active: active,
        period: const Duration(milliseconds: 4000),
        builder: (context, t) {
          final split = Curves.easeOutBack.transform(_seg(t, 0.1, 0.5));
          final share = (0.5 * split).clamp(0.0, 0.52);
          final amount = (600 * _seg(t, 0.1, 0.5)).round();
          final fadeOut = 1 - _seg(t, 0.92, 1.0);
          return Opacity(
            opacity: fadeOut,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Colegiatura · ejemplo',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w700,
                      color: p.onSurfaceVariant,
                    ),
                  ),
                  AppSpacing.v4,
                  Text(
                    '\$1,200',
                    style: AppTypography.mono(
                      fontSize: AppTypography.headline28,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                    ),
                  ),
                  AppSpacing.v12,
                  ClipRRect(
                    borderRadius: AppRadius.br12,
                    child: SizedBox(
                      height: 12,
                      child: Row(
                        children: [
                          Expanded(
                            flex: (share * 1000).round().clamp(1, 1000),
                            child: ColoredBox(
                              key: const ValueKey('mini_split_a'),
                              color: p.primary,
                            ),
                          ),
                          Expanded(
                            flex: (share * 1000).round().clamp(1, 1000),
                            child: ColoredBox(color: p.coral),
                          ),
                          Expanded(
                            flex: ((1 - 2 * share) * 1000).round().clamp(
                              1,
                              1000,
                            ),
                            child: ColoredBox(color: p.surfaceMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppSpacing.v8,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tú \$$amount',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                      Text(
                        'Otro \$$amount',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                          color:
                              Theme.of(context).brightness == Brightness.dark
                              ? p.coral
                              : AppTheme.alertCoralTextLight,
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.v4,
                  Center(
                    child: Text(
                      '50 / 50',
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        fontWeight: FontWeight.w700,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 3. Mensaje que se suaviza: de brusco a cordial, con la aguja de tono.
class MiniToneSoftenWidget extends StatelessWidget {
  final bool active;
  const MiniToneSoftenWidget({super.key, required this.active});

  static const harsh = 'Siempre llegas tarde.';
  static const soft = '¿Podemos confirmar la hora de entrega?';

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Semantics(
      label:
          'Ejemplo: un mensaje brusco se reescribe de forma cordial antes de enviarlo',
      excludeSemantics: true,
      child: _MiniLoop(
        active: active,
        period: const Duration(milliseconds: 5000),
        builder: (context, t) {
          final mix = Curves.easeInOut.transform(_seg(t, 0.35, 0.55));
          final needle = _lerp(
            toneNeedlePosition(ToneLabel.confrontativo, ToneIntensity.medio),
            toneNeedlePosition(ToneLabel.colaborativo, ToneIntensity.medio),
            mix,
          );
          final fadeOut = 1 - _seg(t, 0.93, 1.0);
          return Opacity(
            opacity: fadeOut,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(
                        opacity: 1 - mix,
                        child: _Bubble(
                          text: harsh,
                          bg: p.coralSoft,
                          fg: p.coral,
                        ),
                      ),
                      Opacity(
                        opacity: mix,
                        child: _Bubble(
                          key: const ValueKey('mini_soft_bubble'),
                          text: soft,
                          bg: p.primarySoft,
                          fg: p.primary,
                          check: mix > 0.95,
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.v16,
                  Center(child: ToneNeedle(position: needle, width: 120)),
                  AppSpacing.v4,
                  Center(
                    child: Text(
                      mix < 0.5 ? 'Tono: tenso' : 'Tono: cordial',
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        fontWeight: FontWeight.w700,
                        color: p.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _Bubble extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool check;
  const _Bubble({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
    this.check = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.br16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          if (check) ...[
            AppSpacing.h8,
            DrawnCheck(color: fg, size: 18, strokeWidth: 2.2),
          ],
        ],
      ),
    );
  }
}

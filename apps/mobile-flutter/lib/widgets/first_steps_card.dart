import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'micro_motion.dart';
import 'touchable_scale.dart';

class FirstStep {
  final String label;
  final bool done;
  final VoidCallback onTap;

  /// Etiqueta corta junto al paso (p. ej. «Tu prioridad» segun el objetivo
  /// elegido en la personalizacion).
  final String? badge;
  const FirstStep({
    required this.label,
    required this.done,
    required this.onTap,
    this.badge,
  });
}

/// Marca de un paso: circulo vacio; al completarse se rellena y la palomita se
/// dibuja. Si ya llega completo al montar, se muestra sin animar.
class _StepMark extends StatefulWidget {
  final bool done;
  final Color primary;
  final Color idle;
  final Color onPrimary;
  const _StepMark({
    required this.done,
    required this.primary,
    required this.idle,
    required this.onPrimary,
  });

  @override
  State<_StepMark> createState() => _StepMarkState();
}

class _StepMarkState extends State<_StepMark> {
  late final bool _startedDone = widget.done;

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return AnimatedContainer(
      duration: off ? Duration.zero : const Duration(milliseconds: 220),
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.done ? widget.primary : Colors.transparent,
        border: Border.all(
          color: widget.done ? widget.primary : widget.idle,
          width: 1.5,
        ),
      ),
      child: widget.done
          ? DrawnCheck(
              key: const ValueKey('step_check'),
              color: widget.onPrimary,
              size: 14,
              strokeWidth: 2,
              animate: !_startedDone,
            )
          : null,
    );
  }
}

/// Checklist "N de M" de primeros pasos con anillo de progreso.
/// Puede cerrarse/posponerse y mostrar un mensaje de cierre al completarse
/// antes de ocultarse.
class FirstStepsCard extends StatelessWidget {
  final List<FirstStep> steps;
  final VoidCallback? onDismiss;
  final bool showCompletionCard;
  final VoidCallback? onCompletionClose;

  /// Texto bajo el titulo; por defecto «N de M listos».
  final String? subtitle;

  const FirstStepsCard({
    super.key,
    this.subtitle,
    required this.steps,
    this.onDismiss,
    this.showCompletionCard = false,
    this.onCompletionClose,
  });

  @override
  Widget build(BuildContext context) {
    final doneCount = steps.where((s) => s.done).length;
    final allDone = steps.isNotEmpty && doneCount >= steps.length;
    // Al completar el ultimo paso la tarjeta cambia de forma o se retira con
    // animacion (altura colapsa, salida mas rapida), sin saltos de layout.
    if (allDone && !showCompletionCard) {
      return const AnimatedPresence(child: null);
    }
    return AnimatedPresence(
      child: KeyedSubtree(
        key: ValueKey(allDone ? 'steps-complete' : 'steps-list'),
        child: _card(context, doneCount, allDone),
      ),
    );
  }

  Widget _card(BuildContext context, int doneCount, bool allDone) {

    final theme = Theme.of(context);
    final palette = AppTheme.of(context);
    final primary = theme.colorScheme.primary;

    if (allDone && showCompletionCard) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: AppRadius.br24,
          border: Border.all(color: primary.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProgressRing(
                  value: 1.0,
                  label: '${steps.length}/${steps.length}',
                  color: primary,
                  trackColor: primary.withValues(alpha: 0.18),
                ),
                AppSpacing.h12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '¡Primeros pasos completos!',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tu espacio familiar ya está listo para coordinar con tranquilidad.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.v12,
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onCompletionClose ?? onDismiss,
                icon: const Icon(PhosphorIconsRegular.checkCircle, size: 18),
                label: const Text('Listo, continuar'),
              ),
            ),
          ],
        ),
      );
    }

    final next = steps.firstWhere((s) => !s.done);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                value: doneCount / steps.length,
                label: '$doneCount/${steps.length}',
                color: primary,
                trackColor: primary.withValues(alpha: 0.18),
                labelWidget: VerticalTickerText(
                  '$doneCount/${steps.length}',
                  alignment: Alignment.center,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 48 * 0.28,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              AppSpacing.h12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Primeros pasos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle ?? '$doneCount de ${steps.length} listos',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.v12,
          SpringProgressBar(
            key: const ValueKey('first_steps_bar'),
            value: doneCount / steps.length,
            color: primary,
            trackColor: primary.withValues(alpha: 0.18),
            height: 6,
          ),
          AppSpacing.v8,
          for (final s in steps)
            TouchableScale(
              onTap: s.done ? null : s.onTap,
              semanticLabel: s.done ? '${s.label}, completado' : s.label,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    _StepMark(
                      done: s.done,
                      primary: primary,
                      idle: palette.onSurfaceVariant,
                      onPrimary: theme.colorScheme.onPrimary,
                    ),
                    AppSpacing.h12,
                    Expanded(
                      child: Text(
                        s.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          decoration: s.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: s.done
                              ? palette.onSurfaceVariant
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (!s.done && s.badge != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s8,
                          vertical: AppSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          borderRadius: AppRadius.br12,
                        ),
                        child: Text(
                          s.badge!,
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                      AppSpacing.h8,
                    ],
                    if (!s.done)
                      Icon(
                        PhosphorIconsRegular.caretRight,
                        size: 16,
                        color: palette.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          AppSpacing.v8,
          AuroraGlow(
            color: primary,
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: next.onTap,
                child: AnimatedSwitcher(
                  duration: AppMotion.durationOf(context, AppMotion.popIn),
                  reverseDuration: AppMotion.durationOf(context, AppMotion.popOut),
                  child: Text(next.label, key: ValueKey(next.label)),
                ),
              ),
            ),
          ),
          if (onDismiss != null) ...[
            AppSpacing.v4,
            Center(
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                onPressed: onDismiss,
                child: Text(
                  'Recordarme después',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'touchable_scale.dart';

class FirstStep {
  final String label;
  final bool done;
  final VoidCallback onTap;
  const FirstStep({
    required this.label,
    required this.done,
    required this.onTap,
  });
}

/// Checklist "N de M" de primeros pasos con anillo de progreso.
/// Se oculta cuando todos los pasos estan completos.
class FirstStepsCard extends StatelessWidget {
  final List<FirstStep> steps;
  const FirstStepsCard({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    final doneCount = steps.where((s) => s.done).length;
    if (doneCount >= steps.length) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final next = steps.firstWhere((s) => !s.done);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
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
              ),
              const SizedBox(width: 12),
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
                      '$doneCount de ${steps.length} listos',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final s in steps)
            TouchableScale(
              onTap: s.done ? null : s.onTap,
              semanticLabel: s.done ? '${s.label}, completado' : s.label,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: AppMotion.reduced(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      child: Icon(
                        s.done
                            ? PhosphorIconsRegular.checkCircle
                            : PhosphorIconsRegular.circle,
                        key: ValueKey(s.done),
                        size: 22,
                        color: s.done
                            ? primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          decoration: s.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: s.done
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          AuroraGlow(
            color: primary,
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: next.onTap,
                child: Text(next.label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

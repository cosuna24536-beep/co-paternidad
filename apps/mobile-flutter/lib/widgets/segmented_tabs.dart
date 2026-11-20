import 'package:flutter/material.dart';
import 'app_motion.dart';
import '../theme/app_theme.dart';

/// Pestañas segmentadas planas (Todos / Pendientes / Liquidados ...).
class AppSegmentedTabs<T> extends StatelessWidget {
  final List<T> values;
  final T value;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const AppSegmentedTabs({
    super.key,
    required this.values,
    required this.value,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                child: PressFeedback(
                  child: InkWell(
                    borderRadius: AppRadius.br12,
                    onTap: () => onChanged(v),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: v == value
                            ? (isDark ? AppTheme.surfaceDark : Colors.white)
                            : null,
                        borderRadius: AppRadius.br12,
                        border: v == value
                            ? Border.all(
                                color: isDark
                                    ? AppTheme.outlineDark
                                    : AppTheme.outlineLight,
                              )
                            : null,
                      ),
                      child: Text(
                        labelOf(v),
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: v == value
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: v == value
                              ? primary
                              : (isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

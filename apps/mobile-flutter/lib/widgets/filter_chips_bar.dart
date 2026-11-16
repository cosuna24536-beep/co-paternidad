import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Chip de filtro con objetivo táctil de 48 px.
class AppFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filtro $label',
      child: PressFeedback(
        child: InkWell(
          borderRadius: AppRadius.br12,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color: selected ? primary.withValues(alpha: 0.12) : null,
                  borderRadius: AppRadius.br12,
                  border: Border.all(
                    color: selected
                        ? primary
                        : (isDark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight),
                  ),
                ),
                child: Text(
                  label,
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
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
    );
  }
}

/// Fila de chips + contador "X de Y gastos" y "Limpiar filtros".
class FilterChipsBar<T> extends StatelessWidget {
  final List<T> options;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T?> onChanged;
  final int shown;
  final int total;
  final String noun;

  const FilterChipsBar({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    required this.shown,
    required this.total,
    this.noun = 'gastos',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.s8,
          children: [
            for (final o in options)
              AppFilterChip(
                label: labelOf(o),
                selected: selected == o,
                onTap: () => onChanged(selected == o ? null : o),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '$shown de $total $noun',
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  color: muted,
                ),
              ),
            ),
            if (selected != null)
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                ),
                onPressed: () => onChanged(null),
                child: const Text('Limpiar filtros'),
              ),
          ],
        ),
      ],
    );
  }
}

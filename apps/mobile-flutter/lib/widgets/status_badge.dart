import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum BadgeTone { success, warning, info, neutral, danger }

/// Badge plano de estado (Pagado / Pendiente ...). Sin gradientes.
class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;

  const StatusBadge({super.key, required this.label, required this.tone});

  static Color colorFor(BadgeTone tone, bool isDark) {
    switch (tone) {
      case BadgeTone.success:
        return isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
      case BadgeTone.warning:
        return isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight;
      case BadgeTone.info:
        return isDark ? AppTheme.primaryDark : AppTheme.primaryLight;
      case BadgeTone.danger:
        return AppTheme.errorColor;
      case BadgeTone.neutral:
        return isDark
            ? AppTheme.onSurfaceVariantDark
            : AppTheme.onSurfaceVariantLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = colorFor(tone, isDark);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.br12,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTypography.sans(
          fontSize: AppTypography.caption12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

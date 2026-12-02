import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_custom_icon.dart';
import 'app_motion.dart';

class QuickAction {
  final IconData icon;
  final AppCustomIconId? customIcon;
  final String label;
  final VoidCallback onTap;
  const QuickAction({
    required this.icon,
    this.customIcon,
    required this.label,
    required this.onTap,
  });
}

/// Fila de acciones rápidas: icono + etiqueta, objetivo >= 48 px.
class QuickActionsRow extends StatelessWidget {
  final List<QuickAction> actions;
  const QuickActionsRow({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) AppSpacing.h8,
          Expanded(
            child: Semantics(
              button: true,
              label: actions[i].label,
              excludeSemantics: true,
              child: PressFeedback(
                child: InkWell(
                  borderRadius: AppRadius.br16,
                  onTap: actions[i].onTap,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 72),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s12,
                      horizontal: AppSpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceDark
                          : AppTheme.surfaceLight,
                      borderRadius: AppRadius.br16,
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (actions[i].customIcon != null)
                          AppCustomIcon(
                            actions[i].customIcon!,
                            size: 24,
                            color: theme.colorScheme.primary,
                          )
                        else
                          Icon(
                            actions[i].icon,
                            size: 24,
                          color: theme.colorScheme.primary,
                        ),
                        AppSpacing.v4,
                        Text(
                          actions[i].label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.onSurfaceDark
                                : AppTheme.onSurfaceLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

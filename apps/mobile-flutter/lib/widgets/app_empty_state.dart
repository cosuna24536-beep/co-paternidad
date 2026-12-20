import 'app_illustration.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Estado vacío plano: icono neutro en círculo, una frase y CTA primario.
class AppEmptyState extends StatelessWidget {
  final IconData icon;

  /// Escena de [AppIllustrations]; si se da, reemplaza al icono.
  final String? illustration;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  /// true: la accion se muestra como TextButton (no compite con el CTA de la pantalla).
  final bool secondaryAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    this.illustration,
    required this.title,
    required this.message,
    required this.actionLabel,
    this.onAction,
    this.secondaryAction = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null)
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.surfaceElevatedDark
                    : AppTheme.primarySoftLight.withValues(alpha: 0.45),
                borderRadius: AppRadius.br24,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: AppIllustration(illustration!, height: 112),
            )
          else
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppTheme.surfaceElevatedDark
                    : AppTheme.backgroundLight,
              ),
              child: Icon(icon, size: 28, color: muted),
            ),
          AppSpacing.v16,
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w700,
              color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
            ),
          ),
          AppSpacing.v8,
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              height: 1.4,
              color: muted,
            ),
          ),
          if (onAction != null) ...[
            AppSpacing.v16,
            SizedBox(
              width: double.infinity,
              child: secondaryAction
                  ? TextButton(
                      onPressed: onAction,
                      child: Text(actionLabel),
                    )
                  : ElevatedButton(
                      onPressed: onAction,
                      child: Text(actionLabel),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

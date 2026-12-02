import 'app_illustration.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Tarjeta ilustrada y accionable para estados vacíos amigables en la app.
class EmptyStateCard extends StatelessWidget {
  final IconData icon;

  /// Escena de [AppIllustrations]; si se da, reemplaza al icono.
  final String? illustration;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final Color? accentColor;
  final bool isCompact;

  const EmptyStateCard({
    super.key,
    required this.icon,
    this.illustration,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onActionPressed,
    this.accentColor,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = accentColor ?? (isDark ? AppTheme.primaryDark : AppTheme.primaryLight);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: isCompact ? 12 : 32,
      ),
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 4 : 16,
        vertical: isCompact ? 4 : 12,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark.withAlpha(140) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 10),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null)
            Container(
              padding: EdgeInsets.all(isCompact ? AppSpacing.s8 : AppSpacing.s12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.surfaceElevatedDark
                    : AppTheme.primarySoftLight.withValues(alpha: 0.45),
                borderRadius: AppRadius.br24,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: AppIllustration(illustration!, height: isCompact ? 76 : 112),
            )
          else
            Container(
              width: isCompact ? 44 : 68,
              height: isCompact ? 44 : 68,
              decoration: BoxDecoration(
                color: color.withAlpha(isDark ? 45 : 25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: isCompact ? 22 : 34,
                color: color,
              ),
            ),
          SizedBox(height: isCompact ? 8 : 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppTheme.onSurfaceLight,
            ),
          ),
          SizedBox(height: isCompact ? 4 : 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
            ),
          ),
          if (actionLabel != null && onActionPressed != null) ...[
            SizedBox(height: isCompact ? 12 : 16),
            ElevatedButton.icon(
              onPressed: onActionPressed,
              icon: const Icon(PhosphorIconsRegular.plus, size: 19),
              label: Text(actionLabel!),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: (isDark && accentColor == null)
                    ? AppTheme.backgroundDark
                    : Colors.white,
                minimumSize: const Size(0, 48),
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 24),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

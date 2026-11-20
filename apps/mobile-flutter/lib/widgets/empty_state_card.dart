import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'tactile_3d_button.dart';

/// Tarjeta ilustrada y accionable para estados vacíos amigables en la app.
class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final Color? accentColor;
  final bool isCompact;

  const EmptyStateCard({
    super.key,
    required this.icon,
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
            Tactile3DButton(
              onTap: onActionPressed,
              borderRadius: 16,
              depth: 2.8,
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 16 : 24,
                vertical: isCompact ? 12 : 12,
              ),
              constraints: const BoxConstraints(minHeight: 48),
              backgroundColor: color,
              borderColor: Color.alphaBlend(
                Colors.white.withValues(alpha: isDark ? 0.20 : 0.40),
                color,
              ),
              highlightColor: Colors.white.withValues(alpha: 0.35),
              shadowColor: Color.alphaBlend(
                Colors.black.withValues(alpha: isDark ? 0.50 : 0.30),
                color,
              ),
              semanticLabel: actionLabel,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 19,
                    color: (isDark && accentColor == null)
                        ? AppTheme.backgroundDark
                        : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: 0.2,
                      color: (isDark && accentColor == null)
                          ? AppTheme.backgroundDark
                          : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

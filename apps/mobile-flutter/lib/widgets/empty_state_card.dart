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
    final color = accentColor ?? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE));

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: isCompact ? 16 : 32,
      ),
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 4 : 16,
        vertical: isCompact ? 4 : 12,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withAlpha(140) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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
            width: isCompact ? 50 : 68,
            height: isCompact ? 50 : 68,
            decoration: BoxDecoration(
              color: color.withAlpha(isDark ? 45 : 25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: isCompact ? 26 : 34,
              color: color,
            ),
          ),
          SizedBox(height: isCompact ? 10 : 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          if (actionLabel != null && onActionPressed != null) ...[
            SizedBox(height: isCompact ? 12 : 20),
            Tactile3DButton(
              onTap: onActionPressed,
              borderRadius: 14,
              depth: 2.8,
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 18 : 24,
                vertical: isCompact ? 11 : 13,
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
                        ? const Color(0xFF090D16)
                        : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      letterSpacing: 0.2,
                      color: (isDark && accentColor == null)
                          ? const Color(0xFF090D16)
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

import 'package:flutter/material.dart';
import '../services/haptic_feedback_service.dart';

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
    final color = accentColor ?? theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: isCompact ? 13 : 28,
      ),
      margin: EdgeInsets.symmetric(
        horizontal: isCompact ? 0 : 16,
        vertical: isCompact ? 2 : 12,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isCompact ? 40 : 60,
            height: isCompact ? 40 : 60,
            decoration: BoxDecoration(
              color: color.withAlpha(isDark ? 38 : 22),
              borderRadius: BorderRadius.circular(isCompact ? 11 : 16),
            ),
            child: Icon(
              icon,
              size: isCompact ? 21 : 30,
              color: color,
            ),
          ),
          SizedBox(height: isCompact ? 8 : 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isCompact ? 15 : 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: isCompact ? 4 : 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isCompact ? 12 : 13,
              height: 1.35,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
            ),
          ),
          if (actionLabel != null && onActionPressed != null) ...[
            SizedBox(height: isCompact ? 10 : 18),
            ElevatedButton.icon(
              onPressed: () {
                AppHaptics.light();
                onActionPressed!();
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: isDark && accentColor == null
                    ? const Color(0xFF090D16)
                    : Colors.white,
                minimumSize: Size(0, isCompact ? 40 : 46),
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 16 : 20,
                  vertical: isCompact ? 8 : 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

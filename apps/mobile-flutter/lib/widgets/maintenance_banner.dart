import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Banner informativo no bloqueante mostrado en Inicio cuando maintenance_mode está activo.
class MaintenanceBanner extends StatelessWidget {
  final bool visible;
  final String message;

  static const String fallbackMessage =
      'Estamos realizando tareas de mantenimiento. Algunas funciones podrían tardar un poco más.';

  const MaintenanceBanner({
    super.key,
    required this.visible,
    required this.message,
  });

  @override
  Widget build(BuildContext context) =>
      AnimatedPresence(child: visible ? _content(context) : null);

  Widget _content(BuildContext context) {

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.amberDark : AppTheme.amberLight;
    final bg = isDark ? AppTheme.amberSoftDark : AppTheme.amberSoftLight;
    final titleColor = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    final bodyColor =
        isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;
    final body = message.trim().isNotEmpty ? message.trim() : fallbackMessage;

    return Semantics(
      key: const ValueKey('maintenance-banner'),
      container: true,
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.s12),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.br16,
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                PhosphorIconsRegular.wrench,
                color: accent,
                size: 20,
              ),
            ),
            AppSpacing.h12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Aviso de mantenimiento',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  AppSpacing.v4,
                  Text(
                    body,
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: bodyColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

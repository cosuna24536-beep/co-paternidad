import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Texto breve bajo un boton principal deshabilitado que explica por que.
/// Desaparece (sin saltos bruscos) cuando [reason] es null. Se anuncia a
/// lectores de pantalla como region viva.
class DisabledReason extends StatelessWidget {
  final String? reason;
  const DisabledReason({super.key, required this.reason});

  @override
  Widget build(BuildContext context) {
    final r = reason;
    final palette = AppTheme.of(context);
    final content = r == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                r,
                key: const Key('disabled-reason'),
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          );
    // AnimatedSize con duracion cero re-dirty el layout: sin animacion se
    // devuelve el contenido directo.
    if (AppMotion.reduced(context)) return content;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.topCenter,
      child: content,
    );
  }
}

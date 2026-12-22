import '../demo/demo_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/analytics_service.dart';
import '../services/deep_link_service.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import 'app_notice.dart';

/// Muestra directamente el diálogo de código/enlace de invitación para invitar
/// al otro progenitor desde el checklist u otros accesos rápidos.
/// Devuelve `true` si el usuario compartió o copió la invitación.
Future<bool> showFamilyInviteDialog(
  BuildContext context, {
  Future<String?> Function()? generateCodeOverride,
}) async {
  if (DemoMode.instance.gate('invite')) return false;
  final messenger = ScaffoldMessenger.of(context);
  final loader = generateCodeOverride ?? familyService.generateInviteCode;
  final code = await loader();
  if (!context.mounted) return false;

  if (code == null || code.trim().isEmpty) {
    showAppToastVia(messenger, 'No se pudo generar el código de invitación.', duration: const Duration(seconds: 5));
    return false;
  }

  var shared = false;
  final palette = AppTheme.of(context);
  final theme = Theme.of(context);

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
      title: Row(
        children: [
          Icon(PhosphorIconsRegular.envelopeOpen, color: palette.primary),
          AppSpacing.h8,
          const Expanded(child: Text('Código de Invitación')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Comparte este enlace o código con el otro progenitor para unirse a tu espacio familiar:',
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              color: palette.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          AppSpacing.v16,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.s12,
              horizontal: AppSpacing.s16,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: AppRadius.br12,
              border: Border.all(color: palette.outline),
            ),
            child: Center(
              child: SelectableText(
                code,
                style: AppTypography.mono(
                  fontSize: AppTypography.title22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: palette.onSurface,
                ),
              ),
            ),
          ),
          AppSpacing.v8,
          Text(
            'El código es válido por 48 horas.',
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              color: palette.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx),
          child: const Text('Cerrar'),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            shared = true;
            analyticsService.logInviteShared(method: 'direct_link');
            final directUrl = DeepLinkService.getDirectJoinUrl(code);
            await Clipboard.setData(ClipboardData(text: directUrl));
            HapticFeedback.lightImpact();
            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
            messenger.showSnackBar(
              const SnackBar(
                content: Text('¡Enlace directo copiado al portapapeles!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(PhosphorIconsRegular.link, size: 18),
          label: const Text('Enlace'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 48),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            shared = true;
            analyticsService.logInviteShared(method: 'manual_code');
            await Clipboard.setData(ClipboardData(text: code));
            HapticFeedback.lightImpact();
            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
            messenger.showSnackBar(
              const SnackBar(
                content: Text('¡Código copiado al portapapeles!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(PhosphorIconsRegular.copy, size: 18),
          label: const Text('Código'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 48),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            shared = true;
            analyticsService.logInviteShared(method: 'whatsapp');
            final message = DeepLinkService.buildInviteMessage(code);
            final whatsappUrl = Uri.parse(
              'whatsapp://send?text=${Uri.encodeComponent(message)}',
            );
            try {
              if (await canLaunchUrl(whatsappUrl)) {
                await launchUrl(whatsappUrl);
              } else {
                await SharePlus.instance.share(
                  ShareParams(
                    text: message,
                    subject: 'Invitación a CoParenting MX',
                  ),
                );
              }
            } catch (_) {
              await SharePlus.instance.share(
                ShareParams(
                  text: message,
                  subject: 'Invitación a CoParenting MX',
                ),
              );
            }
            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
          },
          icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
          label: const Text('WhatsApp'),
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            minimumSize: const Size(44, 48),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
        ),
      ],
    ),
  );

  return shared;
}

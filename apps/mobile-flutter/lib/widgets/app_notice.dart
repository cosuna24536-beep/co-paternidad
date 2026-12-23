import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_theme.dart';
import 'app_motion.dart';

/// TAXONOMIA DE AVISOS (emergentes silenciosos). Una sola forma por intencion:
///
/// - TOAST ([showSuccessToast]): exito BREVE y reversible, 3 s, sin accion
///   obligatoria. "Gasto guardado". Nunca para errores ni pendientes.
/// - BANNER PERSISTENTE ([PersistentNotice]): algo que sigue pendiente hasta
///   que alguien actua: invitacion pendiente, gasto vencido, custodia sin
///   confirmar, cambio de custodia sin reconocer. Vive en la pantalla, una
///   accion principal como maximo.
/// - HOJA INFERIOR (showModalBottomSheet): detalle o formulario corto de un
///   elemento (detalle de gasto, recordatorio, nombres del demo).
/// - CONFIRMACION (AlertDialog corto): solo acciones permanentes o delicadas
///   (borrar, cerrar sesion, liquidar, eliminar cuenta).
/// - MODAL a pantalla completa: casi nunca; solo flujos de pago/compra.
///
/// Todos anuncian a lectores de pantalla (liveRegion / announce) y respetan
/// reducir movimiento.

/// Toast de exito breve. Sin color de error; el texto se anuncia al lector.
void showSuccessToast(BuildContext context, String message) =>
    showAppToast(context, message);

/// Toast neutro para exito breve o aviso corto no bloqueante (incluye error
/// recuperable con siguiente paso). Mismo estilo y anuncio que el de exito;
/// admite [action] (Deshacer, Reintentar) y [duration] mayor si la hay.
/// Sin color de alarma: el texto debe decir que paso y que hacer.
void showAppToast(
  BuildContext context,
  String message, {
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  showAppToastVia(
    ScaffoldMessenger.of(context),
    message,
    action: action,
    duration: duration,
  );
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );
}

/// Igual que [showAppToast] cuando solo hay un messenger capturado (tras un
/// await). El anuncio a lector sale del liveRegion del propio contenido.
void showAppToastVia(
  ScaffoldMessengerState messenger,
  String message, {
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      behavior: SnackBarBehavior.floating,
      action: action,
      content: Semantics(liveRegion: true, child: Text(message)),
    ),
    // Sale mas rapido de lo que entra; sin animacion con reducir movimiento.
    snackBarAnimationStyle: AppMotion.reduced(messenger.context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: AppMotion.popIn,
            reverseDuration: AppMotion.popOut,
          ),
  );
}

/// Banner persistente en pantalla (no desaparece solo). Una accion principal.
class PersistentNotice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const PersistentNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = AppTheme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $message',
      child: AnimatedSize(
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: palette.primarySoft,
            borderRadius: AppRadius.br16,
            border: Border.all(color: cs.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(icon, size: 20, color: cs.primary),
                  ),
                  AppSpacing.h8,
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.v4,
              Text(
                message,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: cs.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              AppSpacing.v8,
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  key: const Key('persistent-notice-action'),
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icono por defecto de un cambio de custodia.
const IconData kCustodyChangeIcon = PhosphorIconsRegular.arrowsLeftRight;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_motion.dart';
import '../demo/demo_mode.dart';
import '../theme/app_theme.dart';
import 'notification_service.dart';

/// Texto calmado del priming (antes del permiso del sistema).
const String kNotificationPrimingTitle = 'Avisos solo de lo importante';
const String kNotificationPrimingBody =
    'Te avisamos solo de intercambios y gastos por confirmar.';

/// Estado local del priming (solo en este dispositivo).
enum PrimingState { never, later, accepted }

/// Regla pura: cuando mostrar el priming. Una sola vez, nunca en demo,
/// nunca si el sistema ya permite avisos.
bool shouldShowNotificationPriming({
  required PrimingState state,
  required bool systemEnabled,
  required bool demo,
}) => !demo && !systemEnabled && state == PrimingState.never;

class NotificationPriming {
  static const String key = 'notif_priming_v1';

  static Future<PrimingState> load() async {
    final p = await SharedPreferences.getInstance();
    return switch (p.getString(key)) {
      'later' => PrimingState.later,
      'accepted' => PrimingState.accepted,
      _ => PrimingState.never,
    };
  }

  static Future<void> save(PrimingState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, s.name);
  }

  /// Llamar tras el primer valor (primer gasto o primer evento). El onboarding
  /// NO pide el permiso. Respeta reducir movimiento (hoja estandar).
  static Future<void> maybeShow(BuildContext context) async {
    final state = await load();
    final enabled = await notificationService.notificationsEnabled();
    if (!shouldShowNotificationPriming(
      state: state,
      systemEnabled: enabled,
      demo: DemoMode.instance.active,
    )) {
      return;
    }
    if (!context.mounted) return;
    final accept = await showModalBottomSheet<bool>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const NotificationPrimingSheet(),
    );
    if (accept == true) {
      await save(PrimingState.accepted);
      await notificationService.requestPermissions();
    } else {
      await save(PrimingState.later);
    }
  }
}

class NotificationPrimingSheet extends StatelessWidget {
  const NotificationPrimingSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        0,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              kNotificationPrimingTitle,
              style: AppTypography.display(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
          ),
          AppSpacing.v8,
          Text(
            kNotificationPrimingBody,
            key: const Key('priming-body'),
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              height: 1.4,
              color: palette.onSurfaceVariant,
            ),
          ),
          AppSpacing.v16,
          ElevatedButton(
            key: const Key('priming-accept'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(44, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Activar avisos'),
          ),
          TextButton(
            key: const Key('priming-later'),
            style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ahora no'),
          ),
        ],
      ),
    );
  }
}

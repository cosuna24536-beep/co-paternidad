import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../models/expense_logic.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';
import 'app_motion.dart';

String alertActionLabel(AlertAction a) => switch (a) {
  AlertAction.settle => 'Liquidar mi parte',
  AlertAction.attachReceipt => 'Adjuntar comprobante',
  AlertAction.requestReceipt => 'Solicitar comprobante',
  AlertAction.openCalendar => 'Ver calendario',
};

IconData _alertIcon(AlertKind k) => switch (k) {
  AlertKind.pendingOver7Days => PhosphorIconsRegular.clock,
  AlertKind.swapTomorrow => PhosphorIconsRegular.arrowsLeftRight,
  AlertKind.missingReceipt => PhosphorIconsRegular.receipt,
};

/// Tarjeta plana de alerta derivada; toca para ver comparacion y acciones.
class FamilyAlertCard extends StatelessWidget {
  final FamilyAlert alert;
  final Future<void> Function(AlertAction action, FamilyAlert alert) onAction;

  const FamilyAlertCard({
    super.key,
    required this.alert,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tone = alert.kind == AlertKind.swapTomorrow
        ? BadgeTone.info
        : BadgeTone.warning;
    final color = StatusBadge.colorFor(tone, isDark);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s8),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br16,
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: PressFeedback(
        child: InkWell(
          borderRadius: AppRadius.br16,
          onTap: () => showFamilyAlertDetail(context, alert, onAction),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: Row(
                children: [
                  Icon(_alertIcon(alert.kind), color: color),
                  AppSpacing.h12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert.title,
                          style: AppTypography.sans(
                            fontSize: AppTypography.label14,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.onSurfaceDark
                                : AppTheme.onSurfaceLight,
                          ),
                        ),
                        Text(
                          alert.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(PhosphorIconsRegular.caretRight),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showFamilyAlertDetail(
  BuildContext context,
  FamilyAlert alert,
  Future<void> Function(AlertAction action, FamilyAlert alert) onAction,
) {
  return showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final muted = isDark
          ? AppTheme.onSurfaceVariantDark
          : AppTheme.onSurfaceVariantLight;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            0,
            AppSpacing.s16,
            AppSpacing.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                alert.title,
                style: AppTypography.sans(
                  fontSize: AppTypography.title22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AppSpacing.v4,
              Text(
                alert.message,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: muted,
                ),
              ),
              AppSpacing.v16,
              Text(
                'Comparación',
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
              AppSpacing.v8,
              for (final r in alert.comparison)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          r.label,
                          style: AppTypography.sans(
                            fontSize: AppTypography.label14,
                            color: muted,
                          ),
                        ),
                      ),
                      Text(
                        r.value,
                        style: AppTypography.mono(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              if (alert.actions.isNotEmpty) ...[
                AppSpacing.v16,
                Text(
                  'Acciones sugeridas',
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
                AppSpacing.v8,
                for (final a in alert.actions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(44, 48),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.br16,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          onAction(a, alert);
                        },
                        child: Text(alertActionLabel(a)),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

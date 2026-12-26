import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/settings_summary.dart';
import '../theme/app_theme.dart';

/// Tarjeta resumen al inicio de Ajustes: familia, plan, hijos e invitacion.
class SettingsSummaryCard extends StatelessWidget {
  final SettingsSummary summary;
  final VoidCallback? onInvite;
  final void Function(InviteInfo invite)? onRevoke;
  const SettingsSummaryCard({
    super.key,
    required this.summary,
    this.onInvite,
    this.onRevoke,
  });

  Widget _line(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final palette = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 18, color: palette.primary)),
          AppSpacing.h8,
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(color: palette.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: palette.onSurface,
                    ),
                  ),
                ],
              ),
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Container(
      key: const Key('settings-summary-card'),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              summary.familyName,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
          ),
          AppSpacing.v8,
          _line(context, PhosphorIconsRegular.crown, 'Plan', summary.planLabel),
          _line(
            context,
            PhosphorIconsRegular.baby,
            'Hijos',
            summary.childrenLabel,
          ),
          _line(
            context,
            PhosphorIconsRegular.usersThree,
            'Miembros',
            '${summary.memberCount}',
          ),
          if (summary.splitLabel != null)
            _line(
              context,
              PhosphorIconsRegular.chartPieSlice,
              'Reparto de gastos',
              summary.splitLabel!,
            ),
          if (summary.themeLabel != null)
            _line(
              context,
              PhosphorIconsRegular.moon,
              'Tema',
              summary.themeLabel!,
            ),
          if (summary.remindersLabel != null)
            _line(
              context,
              PhosphorIconsRegular.bell,
              'Recordatorios de custodia',
              summary.remindersLabel!,
            ),
          if (summary.invites != null)
            for (final inv in summary.invites!.take(3))
              Padding(
                key: Key('settings-invite-${inv.ref}'),
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Invitación ${inv.maskedCode} · ${inv.statusLabel}',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    if (inv.isPending && onRevoke != null)
                      TextButton(
                        key: Key('settings-invite-revoke-${inv.ref}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => onRevoke!(inv),
                        child: const Text('Revocar'),
                      ),
                  ],
                ),
              ),
          if (summary.invitePending) ...[
            AppSpacing.v8,
            Container(
              key: const Key('settings-summary-invite'),
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: AppRadius.br12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Falta que se una el otro progenitor.',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  if (onInvite != null)
                    TextButton(
                      onPressed: onInvite,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Invitar'),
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

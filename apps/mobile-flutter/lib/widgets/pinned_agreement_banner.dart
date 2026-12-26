import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/pinned_agreement.dart';
import '../theme/app_theme.dart';

String _dmyHm(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Banner «Acuerdo fijado» encima del chat: texto, fecha del mensaje, quien
/// lo fijo y cuando, enlace al mensaje original. Avisa que la marca es local
/// solo si aun no se sincronizo con el servidor.
class PinnedAgreementBanner extends StatelessWidget {
  final PinnedAgreement agreement;
  final String? myUserId;
  final VoidCallback onViewOriginal;
  final VoidCallback onUnpin;
  const PinnedAgreementBanner({
    super.key,
    required this.agreement,
    required this.myUserId,
    required this.onViewOriginal,
    required this.onUnpin,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final small = AppTypography.sans(
      fontSize: AppTypography.caption12,
      color: palette.onSurfaceVariant,
    );
    return Container(
      key: const Key('pinned-agreement'),
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.br16,
        border: Border.all(color: palette.primary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.pushPin,
                size: 16,
                color: palette.primary,
              ),
              AppSpacing.h8,
              Semantics(
                header: true,
                child: Text(
                  'Acuerdo fijado',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.v4,
          Text(
            pinnedSnippet(agreement.text),
            key: const Key('pinned-text'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              height: 1.35,
              color: palette.onSurface,
            ),
          ),
          AppSpacing.v4,
          Text(
            [
              if (agreement.messageAt != null)
                'Mensaje del ${_dmyHm(agreement.messageAt!.toLocal())}',
              'Fijado por ${agreement.pinnedByLabel(myUserId)} el '
                  '${_dmyHm(agreement.pinnedAt.toLocal())}',
            ].join(' · '),
            key: const Key('pinned-meta'),
            style: small,
          ),
          if (!agreement.synced)
            Text(
              'Marca guardada solo en este dispositivo.',
              key: const Key('pinned-local-note'),
              style: small,
            ),
          Row(
            children: [
              TextButton(
                key: const Key('pinned-view-original'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                onPressed: onViewOriginal,
                child: const Text('Ver mensaje original'),
              ),
              const Spacer(),
              TextButton(
                key: const Key('pinned-unpin'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                onPressed: onUnpin,
                child: const Text('Quitar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

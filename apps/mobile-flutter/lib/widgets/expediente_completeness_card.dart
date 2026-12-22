import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/expediente_completeness.dart';
import '../theme/app_theme.dart';

/// "Documentos X de Y" por hijo/a con los faltantes como lista tranquila y
/// accionable (un boton Agregar por faltante).
class ExpedienteCompletenessCard extends StatelessWidget {
  final List<ChildCompleteness> items;
  final void Function(ChildCompleteness child, EssentialDoc doc) onAdd;
  const ExpedienteCompletenessCard({
    super.key,
    required this.items,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final positive = AppTheme.positiveTextColor(
      Theme.of(context).brightness == Brightness.dark,
    );
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      key: const Key('expediente-completeness'),
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Documentos esenciales',
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
          ),
          Text(
            'Acta de nacimiento, póliza de seguro y convenio legal.',
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              color: palette.onSurfaceVariant,
            ),
          ),
          for (final c in items) ...[
            AppSpacing.v12,
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.childName,
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                Text(
                  c.label,
                  key: Key('completeness-${c.childId}'),
                  style: AppTypography.amount(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w600,
                    color: c.complete ? positive : palette.onSurface,
                  ),
                ),
              ],
            ),
            AppSpacing.v4,
            ClipRRect(
              borderRadius: AppRadius.br12,
              child: LinearProgressIndicator(
                value: c.total == 0 ? 0 : c.have / c.total,
                minHeight: 6,
                backgroundColor: palette.surfaceMuted,
                color: palette.primary,
              ),
            ),
            if (c.complete)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.checkCircle,
                      size: 16,
                      color: positive,
                    ),
                    AppSpacing.h4,
                    Text(
                      'Todo al día',
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final d in c.missing)
                Row(
                  key: Key('missing-${c.childId}-${d.type}'),
                  children: [
                    Expanded(
                      child: Text(
                        'Falta: ${d.label}',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 44),
                      ),
                      onPressed: () => onAdd(c, d),
                      child: const Text('Agregar'),
                    ),
                  ],
                ),
          ],
        ],
      ),
    );
  }
}

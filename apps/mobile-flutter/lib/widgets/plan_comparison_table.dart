import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';

/// Celda de la tabla: palomita, guion (no incluido) o texto corto.
class PlanCell {
  final bool? included; // true palomita, false guion, null usa [text]
  final String? text;
  const PlanCell.yes() : included = true, text = null;
  const PlanCell.no() : included = false, text = null;
  const PlanCell.text(String this.text) : included = null;
}

class PlanComparisonRow {
  final String key;
  final String label;
  final PlanCell free;
  final PlanCell essential;
  final PlanCell plus;
  final bool highlight;
  const PlanComparisonRow(
    this.key,
    this.label,
    this.free,
    this.essential,
    this.plus, {
    this.highlight = false,
  });
}

/// Maximo 5 filas. Solo lo que ya promete el paywall (cuotas IA 10/40, 5
/// gastos gratis, expediente en Plus, una suscripcion por familia).
const List<PlanComparisonRow> kPlanComparisonRows = [
  PlanComparisonRow(
    'gastos',
    'Gastos con reparto',
    PlanCell.text('5'),
    PlanCell.yes(),
    PlanCell.yes(),
  ),
  PlanComparisonRow(
    'reportes',
    'Reportes PDF y bitácora médica',
    PlanCell.no(),
    PlanCell.yes(),
    PlanCell.yes(),
  ),
  PlanComparisonRow(
    'expediente',
    'Expediente PDF para mediador',
    PlanCell.no(),
    PlanCell.no(),
    PlanCell.yes(),
  ),
  PlanComparisonRow(
    'ia',
    'Consultas IA al mes',
    PlanCell.no(),
    PlanCell.text('10'),
    PlanCell.text('40'),
  ),
  PlanComparisonRow(
    'familia',
    '1 plan para ambos',
    PlanCell.no(),
    PlanCell.yes(),
    PlanCell.yes(),
    highlight: true,
  ),
];

/// Tabla comparativa compacta Gratis / Esencial / Plus IA. Precios con cifras
/// tabulares tal como llegan (tienda o lista); no calcula ni cambia precios.
/// Texto de la tabla como RichText: no se confunde con los titulos y precios
/// de las tarjetas de plan (mismas palabras) al buscar `Text` en pantalla.
Widget _t(
  BuildContext context,
  String text,
  TextStyle style, {
  TextAlign align = TextAlign.start,
}) => RichText(
  textAlign: align,
  textScaler: MediaQuery.textScalerOf(context),
  text: TextSpan(text: text, style: style),
);

class PlanComparisonTable extends StatelessWidget {
  final String essentialPrice;
  final String plusPrice;
  final String periodSuffix; // '/ mes' o '/ año'

  const PlanComparisonTable({
    super.key,
    required this.essentialPrice,
    required this.plusPrice,
    required this.periodSuffix,
  });

  Widget _cell(
    BuildContext context,
    PlanCell c,
    String column,
    String rowLabel,
  ) {
    final cs = Theme.of(context).colorScheme;
    if (c.included == true) {
      return Semantics(
        label: '$rowLabel: incluido en $column',
        excludeSemantics: true,
        child: Icon(PhosphorIconsRegular.check, size: 18, color: cs.primary),
      );
    }
    if (c.included == false) {
      return Semantics(
        label: '$rowLabel: no incluido en $column',
        excludeSemantics: true,
        child: Icon(
          PhosphorIconsRegular.minus,
          size: 16,
          color: cs.onSurfaceVariant,
        ),
      );
    }
    return Semantics(
      label: '$rowLabel: ${c.text} en $column',
      excludeSemantics: true,
      child: _t(
        context,
        c.text!,
        AppTypography.amount(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
    );
  }

  Widget _head(BuildContext context, String name, String? price) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        _t(
          context,
          name,
          AppTypography.sans(
            fontSize: AppTypography.caption12,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
          align: TextAlign.center,
        ),
        if (price != null)
          _t(
            context,
            price,
            AppTypography.amount(
              fontSize: AppTypography.caption12,
              color: cs.onSurfaceVariant,
            ),
            align: TextAlign.center,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: 'Comparación de planes',
      child: Container(
        key: const Key('plan-comparison-table'),
        decoration: BoxDecoration(
          border: Border.all(color: cs.outline),
          borderRadius: AppRadius.br16,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(flex: 5, child: SizedBox()),
                Expanded(flex: 2, child: _head(context, 'Gratis', '\$0')),
                Expanded(
                  flex: 3,
                  child: _head(
                    context,
                    'Esencial',
                    '$essentialPrice $periodSuffix',
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: _head(context, 'Plus IA', '$plusPrice $periodSuffix'),
                ),
              ],
            ),
            const Divider(height: AppSpacing.s16),
            for (final r in kPlanComparisonRows)
              Container(
                key: Key('plan-row-${r.key}'),
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                decoration: r.highlight
                    ? BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.10),
                        borderRadius: AppRadius.br12,
                      )
                    : null,
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.s8),
                        child: _t(
                          context,
                          r.label,
                          AppTypography.sans(
                            fontSize: AppTypography.label14,
                            fontWeight: r.highlight
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Center(
                        child: _cell(context, r.free, 'Gratis', r.label),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: _cell(context, r.essential, 'Esencial', r.label),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: _cell(context, r.plus, 'Plus IA', r.label),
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

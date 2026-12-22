import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/expense_timeline.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

/// Barra de reparto con nombre y monto a cada lado. Proporcion = reparto real.
class ExpenseSplitBar extends StatelessWidget {
  final ExpenseSplit split;
  final bool hidden;
  const ExpenseSplitBar({super.key, required this.split, this.hidden = false});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    String money(double v) => hidden ? '***' : '${fmtMoney(v, 2)} MXN';
    Widget side(String name, double amount, int pct, CrossAxisAlignment a) =>
        Expanded(
          child: Column(
            crossAxisAlignment: a,
            children: [
              Text(
                '$name · $pct%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurfaceVariant,
                ),
              ),
              Text(
                money(amount),
                style: AppTypography.amount(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ],
          ),
        );
    return Semantics(
      container: true,
      label:
          'Reparto: ${split.payerName} ${split.payerPct}% ${money(split.payerAmount)}, '
          '${split.otherName} ${split.otherPct}% ${money(split.otherAmount)}',
      excludeSemantics: true,
      child: Column(
        key: const Key('expense-split-bar'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: AppRadius.br12,
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: split.payerPct,
                    child: ColoredBox(
                      key: const Key('split-bar-payer'),
                      color: palette.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: split.otherPct,
                    child: ColoredBox(
                      key: const Key('split-bar-other'),
                      color: palette.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AppSpacing.v8,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              side(
                split.payerName,
                split.payerAmount,
                split.payerPct,
                CrossAxisAlignment.start,
              ),
              AppSpacing.h12,
              side(
                split.otherName,
                split.otherAmount,
                split.otherPct,
                CrossAxisAlignment.end,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _dmy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Linea de tiempo vertical: hito, quien y cuando (solo datos existentes).
class ExpenseTimelineView extends StatelessWidget {
  final List<ExpenseTimelineStep> steps;
  const ExpenseTimelineView({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      key: const Key('expense-timeline'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in steps)
          Padding(
            key: Key('timeline-${s.kind.name}'),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    s.done
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsRegular.circle,
                    size: 18,
                    color: s.done
                        ? palette.secondary
                        : palette.onSurfaceVariant,
                  ),
                ),
                AppSpacing.h8,
                Expanded(
                  child: Text(
                    [
                          s.label,
                          if (s.actor != null) s.actor!,
                          if (s.date != null) _dmy(s.date!),
                        ].join(' · ') +
                        (s.note != null && s.note!.trim().isNotEmpty
                            ? '\n${s.note!.trim()}'
                            : ''),
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: s.done ? FontWeight.w600 : FontWeight.w400,
                      color: s.done
                          ? palette.onSurface
                          : palette.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Miniatura del comprobante. Se descarga con el token de la sesion (nunca
/// una URL publica) y no se usa en notificaciones ni fuera de la app.
/// Si el archivo no es imagen, no se muestra nada (errorBuilder).
class ReceiptThumb extends StatelessWidget {
  final String familyId;
  final String fileId;
  final double size;
  final String? tokenOverride;
  const ReceiptThumb({
    super.key,
    required this.familyId,
    required this.fileId,
    this.size = 48,
    this.tokenOverride,
  });

  @override
  Widget build(BuildContext context) {
    final url =
        '${ApiClient.baseUrl}/families/$familyId/files/$fileId/download';
    return FutureBuilder<String?>(
      future: tokenOverride != null
          ? Future<String?>.value(tokenOverride)
          : ApiClient.getToken(),
      initialData: tokenOverride,
      builder: (context, snap) {
        final token = snap.data;
        if (token == null || token.isEmpty) return const SizedBox.shrink();
        return ExcludeSemantics(
          child: ClipRRect(
            borderRadius: AppRadius.br12,
            child: Image.network(
              url,
              headers: {'Authorization': 'Bearer $token'},
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

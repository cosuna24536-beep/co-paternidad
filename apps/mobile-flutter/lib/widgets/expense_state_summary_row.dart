import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/expense_summary.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import 'state_view.dart';

/// Fila de estados de gastos con etiqueta de texto (no solo color):
/// Por pagar / Por recibir / Recibido / Vencido. Solo clasifica datos
/// existentes; no cambia balances.
class ExpenseStateSummaryRow extends StatelessWidget {
  final ExpenseStateSummary summary;
  final bool hideAmounts;

  const ExpenseStateSummaryRow({
    super.key,
    required this.summary,
    this.hideAmounts = false,
  });

  @override
  Widget build(BuildContext context) {
    if (summary.isEmpty) return const SizedBox.shrink();
    String amt(double v) => hideAmounts ? '***' : fmtMoney(v, 2);
    final chips = <Widget>[
      if (summary.toPayCount > 0)
        StateTokenChip(
          tone: StateTone.pending,
          label:
              'Por pagar: ${summary.toPayCount} · ${amt(summary.toPayAmount)}',
        ),
      if (summary.pendingToReceiveCount > 0)
        StateTokenChip(
          tone: StateTone.pending,
          label: 'Por recibir: ${summary.pendingToReceiveCount}',
        ),
      if (summary.receivedCount > 0)
        _ReceivedChip(
          label:
              'Recibido: ${summary.receivedCount} · ${amt(summary.receivedAmount)}',
        ),
      if (summary.overdueCount > 0)
        StateTokenChip(
          tone: StateTone.overdue,
          label: 'Vencido: ${summary.overdueCount}',
        ),
    ];
    return Padding(
      key: const Key('expense-state-summary'),
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: chips,
      ),
    );
  }
}

class _ReceivedChip extends StatelessWidget {
  final String label;
  const _ReceivedChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final textColor = AppTheme.positiveTextColor(isDark);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s4,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: AppRadius.br12,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(PhosphorIconsRegular.checkCircle, size: 14, color: textColor),
            AppSpacing.h4,
            Flexible(
              child: Text(
                label,
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

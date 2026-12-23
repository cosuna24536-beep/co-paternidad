import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/expense_logic.dart';
import '../models/expense_reminder.dart';
import '../models/expense_timeline.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'expense_sheet_parts.dart';
import 'status_badge.dart';

/// Que pidio el usuario al cerrar la hoja de resumen del gasto.
enum ExpenseSheetAction { fullDetail, reminder }

/// Etiqueta y tono del estado de un gasto (misma regla para la tarjeta de la
/// lista y para la hoja; no se duplica).
({String label, BadgeTone tone}) expenseBadgeSpec(
  Map<dynamic, dynamic> expense,
  DateTime now,
) {
  if (expenseIsPrivate(expense)) {
    return (label: 'Privado', tone: BadgeTone.neutral);
  }
  final st = expenseState(expense);
  if (st == ExpenseState.rejected) {
    return (label: 'Rechazado', tone: BadgeTone.danger);
  }
  if (st == ExpenseState.suggested) {
    return (label: 'Sugerido', tone: BadgeTone.neutral);
  }
  if (st == ExpenseState.approved) {
    return (label: 'Aprobado', tone: BadgeTone.success);
  }
  final settled = isExpenseSettled(expense);
  final overdue = isExpenseOverdue(expense, now);
  return (
    label: settled ? 'Pagado' : (overdue ? 'Vencido' : 'Abierto'),
    tone: settled
        ? BadgeTone.success
        : (overdue ? BadgeTone.danger : BadgeTone.warning),
  );
}

/// Datos ya formateados que muestra la hoja (sin logica de negocio dentro).
class ExpenseSheetData {
  final String title;
  final String amount;
  final String shareLabel;
  final String shareValue;
  final String paidBy;
  final String? purchaseDate;
  final String statusLabel;
  final BadgeTone statusTone;
  final bool hasReceipt;
  final bool canRemind;
  final DateTime? lastReminder;

  /// Reparto real (null en gastos privados o si no se conoce).
  final ExpenseSplit? split;

  /// Hitos reales registrado/revisado/pagado.
  final List<ExpenseTimelineStep> timeline;

  /// Miniatura del comprobante (solo si hay archivo y puede ser imagen).
  final String? receiptFamilyId;
  final String? receiptFileId;
  final bool hideAmounts;

  const ExpenseSheetData({
    required this.title,
    required this.amount,
    required this.shareLabel,
    required this.shareValue,
    required this.paidBy,
    required this.purchaseDate,
    required this.statusLabel,
    required this.statusTone,
    required this.hasReceipt,
    required this.canRemind,
    this.lastReminder,
    this.split,
    this.timeline = const [],
    this.receiptFamilyId,
    this.receiptFileId,
    this.hideAmounts = false,
  });
}

/// Hoja inferior con el resumen del gasto. Cerrarla (fuera, asa, X o atras)
/// devuelve null y no toca la lista. El contenido "crece" desde la fila
/// tocada (escala con origen en la fila) mientras la hoja sube; salida mas
/// rapida que la entrada; sin animacion con "reducir movimiento". Es solo
/// presentacion: no muestra ningun estado nuevo del gasto.
Future<ExpenseSheetAction?> showExpenseDetailSheet(
  BuildContext context, {
  required ExpenseSheetData data,
}) {
  var originX = 0.0;
  final box = context.findRenderObject();
  if (box is RenderBox && box.hasSize) {
    final center = box.localToGlobal(box.size.center(Offset.zero));
    final width = MediaQuery.sizeOf(context).width;
    if (width > 0) originX = ((center.dx / width) * 2 - 1).clamp(-1.0, 1.0);
  }
  return showModalBottomSheet<ExpenseSheetAction>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    sheetAnimationStyle: AppMotion.sheetStyle(context),
    builder: (_) => GrowFromRow(
      originX: originX,
      child: ExpenseDetailSheetBody(data: data),
    ),
  );
}

/// Escala el contenido de una hoja desde un origen sobre ella (la fila que
/// la abrio) siguiendo la animacion de la ruta. No cambia el layout final.
class GrowFromRow extends StatelessWidget {
  final double originX;
  final Widget child;
  const GrowFromRow({super.key, required this.originX, required this.child});

  @override
  Widget build(BuildContext context) {
    final anim = ModalRoute.of(context)?.animation;
    if (anim == null || AppMotion.reduced(context)) return child;
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, c) => Transform.scale(
        scale: 0.94 + 0.06 * Curves.easeOutCubic.transform(anim.value),
        alignment: Alignment(originX, -1.6),
        child: c,
      ),
    );
  }
}

class ExpenseDetailSheetBody extends StatelessWidget {
  final ExpenseSheetData data;
  const ExpenseDetailSheetBody({super.key, required this.data});

  Widget _row(BuildContext context, String label, Widget value, {Key? key}) {
    final palette = AppTheme.of(context);
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          AppSpacing.h12,
          Expanded(
            flex: 6,
            child: Align(alignment: Alignment.centerRight, child: value),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final valueStyle = AppTypography.sans(
      fontSize: AppTypography.label14,
      fontWeight: FontWeight.w600,
      color: palette.onSurface,
    );
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24,
          0,
          AppSpacing.s24,
          AppSpacing.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      data.title,
                      key: const Key('expense-sheet-title'),
                      style: AppTypography.display(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('expense-sheet-close'),
                  tooltip: 'Cerrar',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(PhosphorIconsRegular.x),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(height: 1),
            _row(
              context,
              'Monto total',
              Text(
                data.amount,
                key: const Key('expense-sheet-amount'),
                style: AppTypography.mono(
                  fontSize: AppTypography.title22,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ),
            _row(
              context,
              data.shareLabel,
              Text(
                data.shareValue,
                key: const Key('expense-sheet-share'),
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
            _row(
              context,
              'Quién pagó',
              Text(
                data.paidBy,
                key: const Key('expense-sheet-payer'),
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
            _row(
              context,
              'Fecha de compra',
              Text(
                data.purchaseDate ?? 'No registrada',
                key: const Key('expense-sheet-date'),
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
            _row(
              context,
              'Estado',
              StatusBadge(
                key: const Key('expense-sheet-status'),
                label: data.statusLabel,
                tone: data.statusTone,
              ),
            ),
            if (data.split != null) ...[
              AppSpacing.v8,
              ExpenseSplitBar(split: data.split!, hidden: data.hideAmounts),
              AppSpacing.v8,
            ],
            _row(
              context,
              'Comprobante',
              data.hasReceipt
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (data.receiptFamilyId != null &&
                            data.receiptFileId != null)
                          Padding(
                            key: const Key('expense-sheet-receipt-thumb'),
                            padding: const EdgeInsets.only(right: 8),
                            child: ReceiptThumb(
                              familyId: data.receiptFamilyId!,
                              fileId: data.receiptFileId!,
                            ),
                          ),
                        Flexible(child: TextButton.icon(
                      key: const Key('expense-sheet-receipt'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 48),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () =>
                          Navigator.pop(context, ExpenseSheetAction.fullDetail),
                      icon: const Icon(PhosphorIconsRegular.receipt, size: 18),
                      label: const Text('Adjunto · Ver'),
                    )),
                      ],
                    )
                  : Text(
                      'Sin comprobante',
                      key: const Key('expense-sheet-no-receipt'),
                      textAlign: TextAlign.right,
                      style: valueStyle,
                    ),
            ),
            if (data.timeline.isNotEmpty) ...[
              AppSpacing.v8,
              const Divider(height: 1),
              AppSpacing.v8,
              Semantics(
                header: true,
                child: Text(
                  'Historial del gasto',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurface,
                  ),
                ),
              ),
              ExpenseTimelineView(steps: data.timeline),
            ],
            AppSpacing.v12,
            if (data.canRemind) ...[
              if (data.lastReminder != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Text(
                    'Último recordatorio: ${reminderDateLabel(data.lastReminder!)}',
                    key: const Key('expense-sheet-last-reminder'),
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                key: const Key('expense-sheet-reminder'),
                onPressed: () =>
                    Navigator.pop(context, ExpenseSheetAction.reminder),
                icon: const Icon(PhosphorIconsRegular.bell),
                label: const Text('Enviar recordatorio'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                ),
              ),
              AppSpacing.v8,
            ],
            ElevatedButton(
              key: const Key('expense-sheet-full-detail'),
              onPressed: () =>
                  Navigator.pop(context, ExpenseSheetAction.fullDetail),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(44, 48),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
              ),
              child: const Text('Ver detalle completo'),
            ),
          ],
        ),
      ),
    );
  }
}

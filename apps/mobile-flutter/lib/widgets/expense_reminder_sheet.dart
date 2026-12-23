import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'app_motion.dart';
import '../models/expense_reminder.dart';
import '../theme/app_theme.dart';

/// Hoja de confirmacion de recordatorio: texto EDITABLE antes de enviar.
/// Devuelve el texto confirmado, o null si se cancela. No envia nada por si
/// misma: quien la abre decide como enviar (chat familiar).
Future<String?> showExpenseReminderSheet(
  BuildContext context, {
  required String draft,
  DateTime? lastSent,
}) {
  return showModalBottomSheet<String>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _ReminderBody(draft: draft, lastSent: lastSent),
  );
}

class _ReminderBody extends StatefulWidget {
  final String draft;
  final DateTime? lastSent;
  const _ReminderBody({required this.draft, this.lastSent});

  @override
  State<_ReminderBody> createState() => _ReminderBodyState();
}

class _ReminderBodyState extends State<_ReminderBody> {
  late final TextEditingController _c = TextEditingController(
    text: widget.draft,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.s24,
          0,
          AppSpacing.s24,
          AppSpacing.s16 + inset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enviar recordatorio',
                style: AppTypography.display(
                  fontSize: AppTypography.body16,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
              AppSpacing.v8,
              Text(
                'Se enviará por el chat familiar. Puedes editar el texto antes de enviarlo.',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: palette.onSurfaceVariant,
                ),
              ),
              if (widget.lastSent != null) ...[
                AppSpacing.v8,
                Text(
                  'Último recordatorio: ${reminderDateLabel(widget.lastSent!)}',
                  key: const Key('reminder-last-sent'),
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
              AppSpacing.v12,
              TextField(
                key: const Key('reminder-text'),
                controller: _c,
                minLines: 3,
                maxLines: 6,
                maxLength: 400,
                decoration: const InputDecoration(
                  labelText: 'Mensaje',
                  border: OutlineInputBorder(),
                ),
              ),
              AppSpacing.v12,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 48),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  AppSpacing.h12,
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('reminder-confirm'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(44, 48),
                      ),
                      onPressed: () {
                        final t = _c.text.trim();
                        if (t.isEmpty) return;
                        Navigator.pop(context, t);
                      },
                      icon: const Icon(PhosphorIconsRegular.paperPlaneTilt),
                      label: const Text('Enviar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

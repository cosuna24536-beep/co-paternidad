import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/home_week_strip.dart';
import '../theme/app_palettes.dart';
import '../theme/app_theme.dart';

const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
const _names = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// Franja de 7 dias bajo la tarjeta de custodia: Tu / Otro, hoy marcado,
/// intercambios con icono, linea de proximo intercambio y una sola accion.
class HomeWeekStrip extends StatelessWidget {
  final List<HomeWeekDay> days;
  final NextHandoff? next;
  final DateTime now;
  final VoidCallback onOpenCalendar;
  const HomeWeekStrip({
    super.key,
    required this.days,
    required this.next,
    required this.now,
    required this.onOpenCalendar,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Container(
      key: const Key('home-week-strip'),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: _Cell(day: d, palette: palette),
                ),
            ],
          ),
          AppSpacing.v8,
          Row(
            children: [
              Expanded(
                child: Text(
                  next == null
                      ? 'Sin intercambios esta semana'
                      : handoffLabel(next!, now),
                  key: const Key('home-week-next'),
                  style: AppTypography.amount(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
              TextButton(
                key: const Key('home-week-action'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onOpenCalendar();
                },
                child: const Text('Ver calendario'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final HomeWeekDay day;
  final PaletteColors palette;
  const _Cell({required this.day, required this.palette});

  @override
  Widget build(BuildContext context) {
    final owner = switch (day.isMine) {
      true => 'Tú',
      false => 'Otro',
      null => '—',
    };
    final ownerLong = switch (day.isMine) {
      true => 'contigo',
      false => 'con el otro progenitor',
      null => 'sin turno',
    };
    final i = day.day.weekday - 1;
    final mine = day.isMine == true;
    return Semantics(
      label:
          '${day.isToday ? 'Hoy, ' : ''}${_names[i]} ${day.day.day}: $ownerLong'
          '${day.isHandover ? ', intercambio' : ''}',
      excludeSemantics: true,
      child: Container(
        key: Key('week-cell-${day.day.day}'),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        decoration: BoxDecoration(
          color: mine ? palette.primarySoft : Colors.transparent,
          borderRadius: AppRadius.br12,
          border: day.isToday
              ? Border.all(color: palette.primary, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              day.isToday ? 'Hoy' : _letters[i],
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w500,
                color: palette.onSurfaceVariant,
              ),
            ),
            Text(
              '${day.day.day}',
              style: AppTypography.amount(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
            Text(
              owner,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: mine ? FontWeight.w700 : FontWeight.w500,
                color: mine ? palette.primary : palette.onSurfaceVariant,
              ),
            ),
            SizedBox(
              height: 14,
              child: day.isHandover
                  ? Icon(
                      PhosphorIconsRegular.arrowsLeftRight,
                      size: 12,
                      color: palette.primary,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

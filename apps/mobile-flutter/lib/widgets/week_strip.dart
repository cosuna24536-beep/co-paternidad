import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';

const _weekdayShort = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const _monthShort = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Lunes de la semana que contiene [d].
DateTime startOfWeek(DateTime d) =>
    dateOnly(d).subtract(Duration(days: d.weekday - 1));

/// "Hoy", "Mañana" o "Vie 21 nov".
String agendaDayLabel(DateTime day, DateTime today) {
  final diff = dateOnly(day).difference(dateOnly(today)).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Mañana';
  return '${_weekdayShort[day.weekday - 1]} ${day.day} ${_monthShort[day.month - 1]}';
}

/// Agrupa [items] por día (según [dateOf]) entre [from] y [from]+[days].
/// Devuelve los días en orden cronológico; omite días sin elementos.
List<MapEntry<DateTime, List<T>>> groupByDay<T>(
  List<T> items,
  DateTime? Function(T) dateOf,
  DateTime from,
  int days,
) {
  final start = dateOnly(from);
  final end = start.add(Duration(days: days));
  final map = <DateTime, List<T>>{};
  for (final it in items) {
    final d = dateOf(it);
    if (d == null) continue;
    final k = dateOnly(d);
    if (k.isBefore(start) || !k.isBefore(end)) continue;
    map.putIfAbsent(k, () => []).add(it);
  }
  final keys = map.keys.toList()..sort();
  return [for (final k in keys) MapEntry(k, map[k]!)];
}

/// Tira semanal (Lun-Dom) con bloque de color por padre.
/// [ownerOf]: true = tú, false = otro padre/madre, null = sin turno definido.
class WeekStrip extends StatelessWidget {
  final DateTime weekStart;
  final DateTime today;
  final DateTime? selected;
  final bool? Function(DateTime) ownerOf;
  final bool Function(DateTime) hasEvents;
  final ValueChanged<DateTime> onSelect;
  final Color mineColor;
  final Color otherColor;
  final String otherLabel;
  final bool Function(DateTime)? isHandover;

  /// Hora del intercambio de ese dia (solo si existe un evento con hora).
  final String? Function(DateTime)? handoverTime;

  const WeekStrip({
    super.key,
    required this.weekStart,
    required this.today,
    required this.selected,
    required this.ownerOf,
    required this.hasEvents,
    required this.onSelect,
    required this.mineColor,
    required this.otherColor,
    this.otherLabel = 'Otro',
    this.isHandover,
    this.handoverTime,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final strong = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(builder: (context) {
              final day = weekStart.add(Duration(days: i));
              final owner = ownerOf(day);
              final handover = isHandover?.call(day) ?? false;
              final hTime = handover ? handoverTime?.call(day) : null;
              final isSelected =
                  selected != null && dateOnly(selected!) == dateOnly(day);
              final isToday = dateOnly(today) == dateOnly(day);
              final block = owner == null
                  ? null
                  : (owner ? mineColor : otherColor);
              final otherShort = otherLabel.trim().isEmpty
                  ? 'Otro'
                  : (otherLabel.trim().length > 4
                      ? otherLabel.trim().substring(0, 3)
                      : otherLabel.trim());
              return Semantics(
                button: true,
                selected: isSelected,
                label: '${agendaDayLabel(day, today)}, '
                    '${owner == null ? "sin turno" : owner ? "turno tuyo" : "turno de $otherLabel"}'
                    '${handover ? ", día de entrega${hTime != null ? " a las $hTime" : ""}" : ""}'
                    '${hasEvents(day) ? ", con eventos" : ""}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: AppRadius.br12,
                  onTap: () => onSelect(day),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 104),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8, horizontal: 2),
                    decoration: BoxDecoration(
                      color: block?.withValues(alpha: isDark ? 0.22 : 0.14),
                      borderRadius: AppRadius.br12,
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : (block?.withValues(alpha: 0.5) ??
                                (isDark
                                    ? AppTheme.outlineDark
                                    : AppTheme.outlineLight)),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _weekdayShort[i],
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: muted,
                            ),
                          ),
                        ),
                        AppSpacing.v4,
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${day.day}',
                            style: AppTypography.mono(
                              fontSize: AppTypography.body16,
                              fontWeight:
                                  isToday ? FontWeight.w700 : FontWeight.w500,
                              color: isToday
                                  ? Theme.of(context).colorScheme.primary
                                  : strong,
                            ),
                          ),
                        ),
                        AppSpacing.v4,
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            owner == null ? '–' : (owner ? 'Tú' : otherShort),
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (hasEvents(day))
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (hasEvents(day) && handover)
                                const SizedBox(width: 2),
                              if (handover)
                                Icon(
                                  PhosphorIconsRegular.arrowsLeftRight,
                                  size: 10,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                        if (hTime != null)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              hTime,
                              key: Key('week-handover-time-${day.day}'),
                              style: AppTypography.amount(
                                fontSize: AppTypography.caption12,
                                fontWeight: FontWeight.w800,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }
}

/// Encabezado de grupo de agenda ("Hoy", "Mañana", "Vie 21 nov").
class AgendaDayHeader extends StatelessWidget {
  final String label;
  const AgendaDayHeader({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s16,
        bottom: AppSpacing.s8,
      ),
      child: Text(
        label,
        style: AppTypography.sans(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w700,
          color: isDark
              ? AppTheme.onSurfaceVariantDark
              : AppTheme.onSurfaceVariantLight,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

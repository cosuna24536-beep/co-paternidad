import 'dart:math' as math;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/custody_calendar.dart';
import '../theme/app_theme.dart';
import 'micro_motion.dart';

const _weekHeads = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// Rejilla mensual con banda por progenitor. La banda "Tú" va rellena y la del
/// otro progenitor lleva rayas diagonales e iniciales, asi se distinguen sin
/// depender solo del color.
class CustodyMonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime today;
  final DateTime? selected;
  final DayOwner Function(DateTime) ownerOf;
  final bool Function(DateTime) isHoliday;
  final int Function(DateTime) eventCount;
  final bool Function(DateTime) hasCancelled;
  final bool Function(DateTime)? isHandover;
  final ValueChanged<DateTime> onSelect;
  final String otherLabel;

  /// true = vista "Conmigo": solo se destacan mis dias.
  final bool onlyMine;

  const CustodyMonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.ownerOf,
    required this.isHoliday,
    required this.eventCount,
    required this.hasCancelled,
    this.isHandover,
    required this.onSelect,
    required this.otherLabel,
    this.onlyMine = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final first = DateTime(month.year, month.month, 1);
    final lead = (first.weekday - 1) % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final cells = <DateTime?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final rows = cells.length ~/ 7;

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Text(
                    _weekHeads[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: cells[r * 7 + c] == null
                      ? const SizedBox(height: 56)
                      : _Cell(
                          day: cells[r * 7 + c]!,
                          today: today,
                          selected: selected,
                          owner: ownerOf(cells[r * 7 + c]!),
                          holiday: isHoliday(cells[r * 7 + c]!),
                          events: eventCount(cells[r * 7 + c]!),
                          cancelled: hasCancelled(cells[r * 7 + c]!),
                          handover:
                              isHandover?.call(cells[r * 7 + c]!) ?? false,
                          otherLabel: otherLabel,
                          onlyMine: onlyMine,
                          onTap: onSelect,
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Celda del mes con 3 senales maximo: fondo de custodia (relleno = Tu,
/// rayado = otro progenitor), punto de evento y anillo de hoy. Festivos,
/// entregas y cancelados se leen en el detalle del dia y en Semana.
class _Cell extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final DateTime? selected;
  final DayOwner owner;
  final bool holiday;
  final int events;
  final bool cancelled;
  final bool handover;
  final String otherLabel;
  final bool onlyMine;
  final ValueChanged<DateTime> onTap;

  const _Cell({
    required this.day,
    required this.today,
    required this.selected,
    required this.owner,
    required this.holiday,
    required this.events,
    required this.cancelled,
    this.handover = false,
    required this.otherLabel,
    required this.onlyMine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final secondary = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final strong = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final isToday = dateOnly2(day) == dateOnly2(today);
    final isSel = selected != null && dateOnly2(selected!) == dateOnly2(day);
    final dim = onlyMine && owner != DayOwner.me;

    final ownerText = owner == DayOwner.me
        ? 'contigo'
        : owner == DayOwner.other
        ? 'con $otherLabel'
        : 'sin turno';
    final showMine = owner == DayOwner.me && !dim;
    final showOther = owner == DayOwner.other && !dim;
    final height = math.max(52.0, MediaQuery.textScalerOf(context).scale(52));

    return Semantics(
      button: true,
      selected: isSel,
      excludeSemantics: true,
      label:
          '${day.day}, ${isToday ? "hoy, " : ""}$ownerText'
          '${handover ? ", día de entrega" : ""}'
          '${holiday ? ", festivo" : ""}'
          '${events > 0 ? ", $events eventos" : ""}'
          '${cancelled ? ", hay eventos cancelados" : ""}',
      child: SelectionPop(
        selected: isSel,
        peak: 1.08,
        child: InkWell(
          borderRadius: AppRadius.br12,
          onTap: () => onTap(day),
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            margin: const EdgeInsets.all(1),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: AppRadius.br12,
              color: showMine
                  ? primary.withValues(alpha: isDark ? 0.34 : 0.20)
                  : showOther
                  ? secondary.withValues(alpha: 0.14)
                  : null,
              border: Border.all(
                color: isSel ? strong.withValues(alpha: 0.7) : Colors.transparent,
                width: 1.6,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (showOther)
                  Positioned.fill(
                    child: CustomPaint(
                      key: Key('cell-bg-other-${day.day}'),
                      painter: _StripePainter(secondary.withValues(alpha: 0.30)),
                    ),
                  ),
                if (showMine) SizedBox.shrink(key: Key('cell-bg-mine-${day.day}')),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      key: isToday ? Key('cell-today-ring-${day.day}') : null,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      alignment: Alignment.center,
                      decoration: isToday
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: primary, width: 2),
                            )
                          : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${day.day}',
                          textAlign: TextAlign.center,
                          style: AppTypography.mono(
                            fontSize: AppTypography.label14,
                            fontWeight: isToday || isSel
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: dim ? muted.withValues(alpha: 0.6) : strong,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 6,
                      child: events > 0
                          ? Container(
                              key: Key('cell-dot-${day.day}'),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: strong,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

DateTime dateOnly2(DateTime d) => DateTime(d.year, d.month, d.day);

class _StripePainter extends CustomPainter {
  final Color color;
  _StripePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    for (double x = -size.height; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) => old.color != color;
}

/// Leyenda con muestras de banda.
class CustodyLegend extends StatelessWidget {
  final String otherLabel;
  final bool showHandoverLegend;
  const CustodyLegend({
    super.key,
    required this.otherLabel,
    this.showHandoverLegend = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final amber = isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    Widget item(Widget swatch, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: AppSpacing.s16,
      runSpacing: AppSpacing.s8,
      alignment: WrapAlignment.center,
      children: [
        item(
          Container(
            width: 26,
            height: 14,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          'Tú',
        ),
        item(
          Container(
            width: 26,
            height: 14,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: secondary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: secondary, width: 1.2),
            ),
            child: CustomPaint(
              painter: _StripePainter(secondary.withValues(alpha: 0.45)),
            ),
          ),
          otherLabel,
        ),
        if (showHandoverLegend)
          item(
            Icon(
              PhosphorIconsRegular.arrowsLeftRight,
              size: 14,
              color: theme.colorScheme.primary,
            ),
            'Entrega',
          ),
        item(
          Icon(PhosphorIconsRegular.flag, size: 14, color: amber),
          'Festivo',
        ),
        item(
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppTheme.errorColor,
              shape: BoxShape.circle,
            ),
          ),
          'Cancelado',
        ),
      ],
    );
  }
}

/// Leyenda compacta y colapsable del mes. Se muestra abierta la primera vez
/// (se recuerda en este dispositivo) y luego queda cerrada tras un toque.
class CollapsibleCustodyLegend extends StatefulWidget {
  final String otherLabel;

  /// Solo pruebas: fuerza el estado inicial sin leer preferencias.
  final bool? initiallyExpanded;
  const CollapsibleCustodyLegend({
    super.key,
    required this.otherLabel,
    this.initiallyExpanded,
  });

  static const String seenKey = 'calendar_legend_seen_v1';

  @override
  State<CollapsibleCustodyLegend> createState() =>
      _CollapsibleCustodyLegendState();
}

class _CollapsibleCustodyLegendState extends State<CollapsibleCustodyLegend> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyExpanded != null) {
      _open = widget.initiallyExpanded!;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final seen = p.getBool(CollapsibleCustodyLegend.seenKey) ?? false;
    if (!seen) await p.setBool(CollapsibleCustodyLegend.seenKey, true);
    if (mounted) setState(() => _open = !seen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final secondary = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final strong = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    Widget item(Widget swatch, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.sans(
            fontSize: AppTypography.caption12,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.center,
          child: TextButton.icon(
            key: const Key('calendar-legend-toggle'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
            onPressed: () => setState(() => _open = !_open),
            icon: Icon(
              _open ? PhosphorIconsRegular.caretUp : PhosphorIconsRegular.caretDown,
              size: 16,
            ),
            label: Text(_open ? 'Ocultar leyenda' : 'Leyenda'),
          ),
        ),
        if (_open)
          Wrap(
            key: const Key('calendar-legend-items'),
            spacing: AppSpacing.s16,
            runSpacing: AppSpacing.s8,
            alignment: WrapAlignment.center,
            children: [
              item(
                Container(
                  width: 22,
                  height: 14,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.34 : 0.20),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                'Tú',
              ),
              item(
                Container(
                  width: 22,
                  height: 14,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: CustomPaint(
                    painter: _StripePainter(secondary.withValues(alpha: 0.30)),
                  ),
                ),
                widget.otherLabel,
              ),
              item(
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: primary, width: 2),
                  ),
                ),
                'Hoy',
              ),
              item(
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: strong, shape: BoxShape.circle),
                ),
                'Evento',
              ),
            ],
          ),
      ],
    );
  }
}

/// "Noches este mes": conteo y porcentaje por progenitor (estilo Parenting Report).
class OvernightSummaryCard extends StatelessWidget {
  final OvernightSummary summary;
  final String otherLabel;

  const OvernightSummaryCard({
    super.key,
    required this.summary,
    required this.otherLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final secondary = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final strong = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    final bigText = MediaQuery.textScalerOf(context).scale(1.0) > 1.25;

    if (summary.assigned == 0) {
      return Text(
        'Sin turnos fijos este mes: no hay noches que contar.',
        style: TextStyle(fontSize: 14, color: muted),
      );
    }

    Widget kpiCard(
      String label,
      int n,
      int pct,
      Color color,
      bool striped,
    ) => Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: isDark ? palette.surfaceElevated : palette.surfaceMuted,
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: striped
              ? secondary.withValues(alpha: 0.35)
              : theme.colorScheme.primary.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: striped ? color.withValues(alpha: 0.18) : color,
                  borderRadius: BorderRadius.circular(4),
                  border: striped ? Border.all(color: color, width: 1.2) : null,
                ),
                child: striped
                    ? CustomPaint(
                        painter: _StripePainter(color.withValues(alpha: 0.45)),
                      )
                    : null,
              ),
              AppSpacing.h8,
              Expanded(
                child: Text(
                  'Noches $label',
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          AppSpacing.v8,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$n ($pct%)',
              style: AppTypography.mono(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: striped ? secondary : theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bigText) ...[
          kpiCard(
            'contigo',
            summary.mine,
            summary.minePct,
            theme.colorScheme.primary,
            false,
          ),
          AppSpacing.v8,
          kpiCard(
            'con $otherLabel',
            summary.other,
            summary.otherPct,
            secondary,
            true,
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: kpiCard(
                  'contigo',
                  summary.mine,
                  summary.minePct,
                  theme.colorScheme.primary,
                  false,
                ),
              ),
              AppSpacing.h8,
              Expanded(
                child: kpiCard(
                  'con $otherLabel',
                  summary.other,
                  summary.otherPct,
                  secondary,
                  true,
                ),
              ),
            ],
          ),
        AppSpacing.v12,
        LayoutBuilder(
          builder: (context, constraints) => Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      Expanded(
                        flex: summary.mine == 0 ? 0 : summary.mine,
                        child: Container(color: theme.colorScheme.primary),
                      ),
                      Expanded(
                        flex: summary.other == 0 ? 0 : summary.other,
                        child: Container(
                          decoration: BoxDecoration(
                            color: secondary.withValues(alpha: 0.35),
                            border: Border(
                              left: BorderSide(
                                color: theme.colorScheme.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 2,
                height: 14,
                color: strong.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
        if (summary.unassigned > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: Text(
              '${summary.unassigned} días sin turno fijo no se cuentan.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ),
      ],
    );
  }
}

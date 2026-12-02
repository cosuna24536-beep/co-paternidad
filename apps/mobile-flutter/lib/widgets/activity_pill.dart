import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../models/custody_calendar.dart';
import '../theme/app_theme.dart';

Color activityColor(ActivityKind k, bool isDark) => switch (k) {
      ActivityKind.custodia => isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
      ActivityKind.visita => isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
      ActivityKind.entrega => isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
      ActivityKind.evento => AppTheme.categoryPalette[3],
    };

IconData activityIcon(ActivityKind k) => switch (k) {
      ActivityKind.custodia => PhosphorIconsRegular.house,
      ActivityKind.visita => PhosphorIconsRegular.heart,
      ActivityKind.entrega => PhosphorIconsRegular.arrowsLeftRight,
      ActivityKind.evento => PhosphorIconsRegular.calendar,
    };

/// Pildora suave por tipo de actividad: icono + etiqueta de texto + tinte.
class ActivityPill extends StatelessWidget {
  final ActivityKind kind;
  final String? label;
  const ActivityPill({super.key, required this.kind, this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = activityColor(kind, isDark);
    final text = label ?? activityLabel(kind);
    return Semantics(
      label: 'Tipo: $text',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: isDark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(activityIcon(kind), size: 14, color: c),
            AppSpacing.h4,
            Text(
              text,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: FontWeight.w700,
                color: c,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _weekdayLong = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const _monthLong = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// Encabezado del dia: numero grande, dia de la semana y mes.
class AgendaDateHeader extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final Widget? trailing;
  const AgendaDateHeader({super.key, required this.day, required this.isToday, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;
    final weekday = _weekdayLong[day.weekday - 1];
    final month = _monthLong[day.month - 1];
    return Semantics(
      header: true,
      label: '$weekday ${day.day} de $month de ${day.year}${isToday ? ', hoy' : ''}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: AppTypography.sans(
              fontSize: AppTypography.display44,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ).copyWith(height: 1.0),
          ),
          AppSpacing.h12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isToday ? '$weekday · Hoy' : weekday,
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  '$month de ${day.year}',
                  style: AppTypography.sans(fontSize: AppTypography.label14, color: muted),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Tarjeta de agenda: pildora de tipo + titulo + lineas de detalle.
class ActivityCard extends StatelessWidget {
  final ActivityKind kind;
  final String title;
  final String? subtitle;
  const ActivityCard({super.key, required this.kind, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;
    final c = activityColor(kind, isDark);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: c.withValues(alpha: isDark ? 0.10 : 0.07),
        borderRadius: AppRadius.br24,
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ActivityPill(kind: kind),
          AppSpacing.v8,
          Text(
            title,
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (subtitle != null) ...[
            AppSpacing.v4,
            Text(subtitle!, style: AppTypography.sans(fontSize: AppTypography.label14, color: muted)),
          ],
        ],
      ),
    );
  }
}

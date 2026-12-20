import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/home_summary.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import 'app_custom_icon.dart';
import 'app_motion.dart';
import 'app_motion_extras.dart';
import 'family_avatar.dart';

BoxDecoration _cardDecoration(BuildContext context, {Color? border}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
    borderRadius: AppRadius.br24,
    border: Border.all(
      color: border ?? (isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
    ),
  );
}

/// Tarjeta prioritaria: de quien es la custodia hoy y cuando es la entrega.
class HomePriorityCard extends StatelessWidget {
  final CustodyRun? run;
  final String Function(String? userId) nameOf;
  final String? myUserId;
  final String childrenLabel;
  final String? arrangementLabel;
  final bool flexibleOrNoTurn;
  final DateTime now;
  final VoidCallback onTap;
  final List<({DateTime day, bool? isMine, bool isHandover})>? weekStripDays;
  final List<String> childNames;
  final String? otherInitial;

  const HomePriorityCard({
    super.key,
    required this.run,
    required this.nameOf,
    required this.myUserId,
    required this.childrenLabel,
    this.arrangementLabel,
    required this.flexibleOrNoTurn,
    required this.now,
    required this.onTap,
    this.weekStripDays,
    this.childNames = const [],
    this.otherInitial,
  });

  String? _countdownLabel(DateTime? handoff) {
    if (handoff == null) return null;
    final diff = dayOnly(handoff).difference(dayOnly(now)).inDays;
    if (diff <= 0) return 'Hoy';
    if (diff == 1) return 'Mañana';
    return 'En $diff días';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = run;
    final String headline;
    final List<String> lines = [];
    if (r == null) {
      headline = 'Hoy sin turno fijo';
      lines.add(
        flexibleOrNoTurn
            ? 'El régimen es flexible: acuerden los días en el calendario.'
            : 'Aún no hay un régimen de custodia activo.',
      );
    } else {
      final mine = r.holderId == myUserId;
      headline = mine
          ? 'Hoy están contigo'
          : 'Hoy están con ${nameOf(r.holderId)}';
      if (r.since != null) {
        lines.add('Desde ${relativeDayLabel(r.since!, now)}');
      }
      if (r.handoffDay != null && r.nextHolderId != null) {
        lines.add(
          'Próxima entrega ${relativeDayLabel(r.handoffDay!, now)} · '
          '${nameOf(r.holderId)} → ${nameOf(r.nextHolderId)}',
        );
      } else if (r.handoffDay != null) {
        lines.add('Termina ${relativeDayLabel(r.handoffDay!, now)}');
      }
    }

    final palette = AppTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final heroBg = isDark ? palette.surface : palette.primary;
    final heroBgDeep = isDark ? palette.surfaceElevated : palette.primaryDeep;
    final heroTitleColor = isDark ? palette.primary : Colors.white;
    final heroSubColor = isDark
        ? palette.onSurfaceVariant
        : Colors.white.withValues(alpha: 0.92);
    final heroChipBg = isDark
        ? palette.primarySoft
        : Colors.white.withValues(alpha: 0.16);
    final heroIconColor = isDark ? palette.primary : Colors.white;
    final countdown = _countdownLabel(r?.handoffDay);
    final visibleAvatars = childNames.take(2).toList();

    return Semantics(
      button: true,
      label: '$headline. ${lines.join('. ')}',
      child: PressFeedback(
        child: InkWell(
          borderRadius: AppRadius.br24,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 100),
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [heroBg, heroBgDeep],
              ),
              borderRadius: AppRadius.br24,
              border: Border.all(
                color: isDark
                    ? palette.primary.withValues(alpha: 0.35)
                    : palette.primaryDeep.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.primary.withValues(alpha: isDark ? 0.18 : 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: heroChipBg,
                        borderRadius: AppRadius.br16,
                      ),
                      alignment: Alignment.center,
                      child: AppCustomIcon(
                        AppCustomIconId.intercambio,
                        size: 24,
                        color: heroIconColor,
                      ),
                    ),
                    AppSpacing.h12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: AppSpacing.s8,
                                  runSpacing: AppSpacing.s4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      childrenLabel.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: heroSubColor,
                                      ),
                                    ),
                                    if (arrangementLabel != null &&
                                        arrangementLabel!.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.s8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: heroChipBg,
                                          borderRadius: AppRadius.br12,
                                        ),
                                        child: Text(
                                          arrangementLabel!,
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.caption12,
                                            fontWeight: FontWeight.w700,
                                            color: heroTitleColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (visibleAvatars.isNotEmpty) ...[
                                AppSpacing.h8,
                                ExcludeSemantics(
                                  child: SizedBox(
                                    width: visibleAvatars.length == 1 ? 28 : 48,
                                    height: 28,
                                    child: Stack(
                                      children: [
                                        for (var i = 0; i < visibleAvatars.length; i++)
                                          Positioned(
                                            left: i * 18.0,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: isDark ? palette.surface : Colors.white,
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: FamilyAvatar(
                                                variant: FamilyAvatarVariant.forChild(
                                                  name: visibleAvatars[i],
                                                  index: i,
                                                ),
                                                radius: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          AppSpacing.v4,
                          Text(
                            headline,
                            style: AppTypography.display(
                              fontSize: AppTypography.title22,
                              fontWeight: FontWeight.w700,
                              color: heroTitleColor,
                            ),
                          ),
                          for (var i = 0; i < lines.length; i++) ...[
                            AppSpacing.v4,
                            if (countdown != null &&
                                i == lines.length - 1 &&
                                r?.handoffDay != null)
                              Wrap(
                                spacing: AppSpacing.s8,
                                runSpacing: AppSpacing.s4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    lines[i],
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.label14,
                                      color: heroSubColor,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.s8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark ? palette.primarySoft : Colors.white,
                                      borderRadius: AppRadius.br12,
                                    ),
                                    child: Text(
                                      countdown,
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? palette.primary : palette.primaryDeep,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                lines[i],
                                style: AppTypography.sans(
                                  fontSize: AppTypography.label14,
                                  color: heroSubColor,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    AppSpacing.h4,
                    Icon(PhosphorIconsRegular.caretRight, color: heroSubColor),
                  ],
                ),
                if (weekStripDays != null && weekStripDays!.length == 7) ...[
                  AppSpacing.v12,
                  _HomeMiniWeekStrip(
                    days: weekStripDays!,
                    now: now,
                    isDark: isDark,
                    otherInitial: (otherInitial != null && otherInitial!.isNotEmpty)
                        ? otherInitial!.characters.first.toUpperCase()
                        : 'C',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeMiniWeekStrip extends StatelessWidget {
  final List<({DateTime day, bool? isMine, bool isHandover})> days;
  final DateTime now;
  final bool isDark;
  final String otherInitial;

  const _HomeMiniWeekStrip({
    required this.days,
    required this.now,
    required this.isDark,
    required this.otherInitial,
  });

  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final today = dayOnly(now);

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? palette.surfaceElevated.withValues(alpha: 0.75)
              : Colors.white.withValues(alpha: 0.14),
          borderRadius: AppRadius.br16,
        ),
        child: Row(
          children: [
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Builder(
                  builder: (_) {
                    final d = days[i];
                    final isToday = dayOnly(d.day) == today;
                    final mine = d.isMine;
                    final pillBg = mine == true
                        ? (isDark ? palette.primary : Colors.white)
                        : mine == false
                            ? (isDark
                                ? palette.surface
                                : Colors.white.withValues(alpha: 0.14))
                            : Colors.transparent;
                    final pillFg = mine == true
                        ? (isDark ? cs.onPrimary : palette.primaryDeep)
                        : (isDark ? palette.onSurface : Colors.white);
                    final labelColor = isDark
                        ? palette.onSurfaceVariant
                        : Colors.white.withValues(alpha: 0.88);
                    final mark = mine == null
                        ? '${d.day.day}'
                        : (mine ? 'T' : otherInitial);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _letters[(d.day.weekday - 1) % 7],
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                              color: isToday
                                  ? (isDark ? palette.primary : Colors.white)
                                  : labelColor,
                            ),
                          ),
                        ),
                        AppSpacing.v4,
                        Container(
                          width: 30,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: AppRadius.br12,
                            border: isToday
                                ? Border.all(
                                    color: isDark ? palette.primary : Colors.white,
                                    width: 1.8,
                                  )
                                : mine == false
                                    ? Border.all(
                                        color: isDark
                                            ? palette.outline
                                            : Colors.white.withValues(alpha: 0.45),
                                        width: 1,
                                      )
                                    : null,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mark,
                                    style: AppTypography.mono(
                                      fontSize: AppTypography.caption12,
                                      fontWeight: FontWeight.w700,
                                      color: pillFg,
                                    ),
                                  ),
                                  if (d.isHandover) ...[
                                    const SizedBox(width: 2),
                                    Icon(
                                      PhosphorIconsRegular.arrowsLeftRight,
                                      size: 10,
                                      color: pillFg,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class HomeMetric {
  final IconData icon;
  final AppCustomIconId? customIcon;
  final String label;
  final String value;
  final String detail;
  final VoidCallback onTap;
  const HomeMetric({
    required this.icon,
    this.customIcon,
    required this.label,
    required this.value,
    required this.detail,
    required this.onTap,
  });
}

/// Fila de 3 metricas tocables.
class HomeMetricsRow extends StatelessWidget {
  final List<HomeMetric> metrics;

  /// Sin caja propia: para ir dentro de otra tarjeta (Región Común).
  final bool flat;
  const HomeMetricsRow({super.key, required this.metrics, this.flat = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Con letra grande el icono va arriba y la etiqueta usa todo el ancho.
    final bigText = MediaQuery.textScalerOf(context).scale(1.0) > 1.15;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0) AppSpacing.h8,
            Expanded(
              child: Semantics(
                button: true,
                label:
                    '${metrics[i].label}: ${metrics[i].value}, '
                    '${metrics[i].detail}',
                child: PressFeedback(
                  child: InkWell(
                    borderRadius: AppRadius.br16,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      metrics[i].onTap();
                    },
                    child: Container(
                      constraints: BoxConstraints(minHeight: flat ? 72 : 96),
                      padding: flat
                          ? const EdgeInsets.symmetric(vertical: AppSpacing.s4)
                          : const EdgeInsets.all(AppSpacing.s12),
                      decoration: flat
                          ? null
                          : _cardDecoration(
                              context,
                            ).copyWith(borderRadius: AppRadius.br16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flex(
                            direction: bigText ? Axis.vertical : Axis.horizontal,
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: bigText
                                ? CrossAxisAlignment.start
                                : CrossAxisAlignment.center,
                            children: [
                              if (metrics[i].customIcon != null)
                                AppCustomIcon(
                                  metrics[i].customIcon!,
                                  size: 16,
                                  color: cs.primary,
                                )
                              else
                                Icon(
                                  metrics[i].icon,
                                  size: 16,
                                  color: cs.primary,
                                ),
                              AppSpacing.h4,
                              Flexible(
                                fit: bigText ? FlexFit.loose : FlexFit.tight,
                                child: Text(
                                  metrics[i].label,
                                  maxLines: bigText ? 3 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.caption12,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.v8,
                          Text(
                            metrics[i].value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.display(
                              fontSize: AppTypography.title22,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          Text(
                            metrics[i].detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class PlanItem {
  final IconData icon;
  final String title;
  final String detail;
  const PlanItem(this.icon, this.title, this.detail);
}

/// "Plan de hoy" + tira de hitos de los proximos 7 dias.
class TodayPlanCard extends StatelessWidget {
  final DateTime now;
  final List<PlanItem> items;
  final List<Milestone> milestones;
  final VoidCallback onOpenCalendar;
  final Widget? footer;

  const TodayPlanCard({
    super.key,
    required this.now,
    required this.items,
    required this.milestones,
    required this.onOpenCalendar,
    this.footer,
  });

  static IconData _milestoneIcon(String kind) => switch (kind) {
    'entrega' => PhosphorIconsRegular.arrowsLeftRight,
    'gasto' => PhosphorIconsRegular.receipt,
    _ => PhosphorIconsRegular.calendar,
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Plan de hoy',
                  style: AppTypography.display(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
              Text(
                _todayLabel(now),
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          AppSpacing.v12,
          if (items.isEmpty)
            Row(
              children: [
                Icon(PhosphorIconsRegular.checkCircle, color: cs.secondary),
                AppSpacing.h12,
                Expanded(
                  child: Text(
                    'Nada programado para hoy.',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            )
          else
            for (final it in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(it.icon, size: 20, color: cs.primary),
                    AppSpacing.h12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sans(
                              fontSize: AppTypography.label14,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                          if (it.detail.isNotEmpty)
                            Text(
                              it.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          if (milestones.isNotEmpty) ...[
            AppSpacing.v4,
            Text(
              'Próximos 7 días',
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: cs.onSurfaceVariant,
              ),
            ),
            AppSpacing.v8,
            SizedBox(
              height: (68 * MediaQuery.textScalerOf(context).scale(1.0)).clamp(
                68.0,
                104.0,
              ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: milestones.length,
                separatorBuilder: (_, _) => AppSpacing.h8,
                itemBuilder: (_, i) {
                  final m = milestones[i];
                  return Semantics(
                    button: true,
                    label: '${relativeDayLabel(m.day, now)}: ${m.title}',
                    child: PressFeedback(
                      child: InkWell(
                        borderRadius: AppRadius.br16,
                        onTap: onOpenCalendar,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 132,
                            maxWidth: 200,
                            minHeight: 48,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: AppSpacing.s8,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.08),
                            borderRadius: AppRadius.br16,
                          ),
                          child: ParallaxShift(extent: 8, child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _milestoneIcon(m.kind),
                                    size: 14,
                                    color: cs.primary,
                                  ),
                                  AppSpacing.h4,
                                  Text(
                                    relativeDayLabel(m.day, now),
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.caption12,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                m.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sans(
                                  fontSize: AppTypography.caption12,
                                  color: cs.onSurface,
                                ),
                              ),
                            ],
                          )),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (footer != null) ...[AppSpacing.v12, footer!],
        ],
      ),
    );
  }

  static String _todayLabel(DateTime now) {
    const dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${dias[now.weekday - 1]} ${now.day} ${meses[now.month - 1]}';
  }
}

/// Tarjeta de balance financiero real para Inicio (datos de la API).
class HomeBalanceCard extends StatelessWidget {
  final double theyOwe;
  final double iOwe;
  final int pendingCount;
  final String? otherParentName;
  final VoidCallback onOpenExpenses;

  /// Contenido dentro de la misma tarjeta (p. ej. métricas planas).
  final Widget? footer;

  const HomeBalanceCard({
    super.key,
    required this.theyOwe,
    required this.iOwe,
    required this.pendingCount,
    this.otherParentName,
    required this.onOpenExpenses,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final net = theyOwe - iOwe;
    final isEven = net.abs() < 0.01;
    final inMyFavor = net > 0;

    final String statusLabel;
    final String amountText;
    final Color badgeBg;
    final Color badgeFg;
    final IconData badgeIcon;

    if (isEven) {
      statusLabel = 'Cuentas al corriente';
      amountText = fmtMoney(0, 0);
      badgeBg = palette.primarySoft;
      badgeFg = palette.primary;
      badgeIcon = PhosphorIconsRegular.checkCircle;
    } else if (inMyFavor) {
      statusLabel = 'Saldo a tu favor';
      amountText = fmtMoney(net.abs(), 0);
      badgeBg = palette.primarySoft;
      badgeFg = palette.primary;
      badgeIcon = PhosphorIconsRegular.arrowDownLeft;
    } else {
      statusLabel = 'Pendiente por liquidar';
      amountText = fmtMoney(net.abs(), 0);
      badgeBg = palette.coralSoft;
      badgeFg = palette.coral;
      badgeIcon = PhosphorIconsRegular.arrowUpRight;
    }

    return Semantics(
      button: true,
      label: '$statusLabel: $amountText. Toca para ver gastos y saldar.',
      child: PressFeedback(
        child: InkWell(
          borderRadius: AppRadius.br24,
          onTap: () {
            HapticFeedback.selectionClick();
            onOpenExpenses();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: _cardDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(badgeIcon, size: 20, color: badgeFg),
                    ),
                    AppSpacing.h12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BALANCE COMPARTIDO',
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            statusLabel,
                            style: AppTypography.display(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          amountText,
                          style: AppTypography.display(
                            fontSize: AppTypography.title22,
                            fontWeight: FontWeight.w700,
                            color: badgeFg,
                          ),
                        ),
                        if (pendingCount > 0)
                          Text(
                            '$pendingCount pendiente${pendingCount == 1 ? '' : 's'}',
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (theyOwe > 0 || iOwe > 0) ...[
                  AppSpacing.v12,
                  ClipRRect(
                    borderRadius: AppRadius.br12,
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          if (theyOwe > 0)
                            Expanded(
                              flex: (theyOwe * 100).round().clamp(1, 1000000),
                              child: Container(color: palette.primary),
                            ),
                          if (theyOwe > 0 && iOwe > 0)
                            Container(width: 2, color: palette.surface),
                          if (iOwe > 0)
                            Expanded(
                              flex: (iOwe * 100).round().clamp(1, 1000000),
                              child: Container(color: palette.coral),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                AppSpacing.v12,
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: AppSpacing.s8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: AppRadius.br12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              otherParentName != null &&
                                      otherParentName!.isNotEmpty
                                  ? '$otherParentName te debe'
                                  : 'Te deben',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                            AppSpacing.v4,
                            Text(
                              fmtMoney(theyOwe, 0),
                              style: AppTypography.sans(
                                fontSize: AppTypography.body16,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AppSpacing.h8,
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: AppSpacing.s8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: AppRadius.br12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              otherParentName != null &&
                                      otherParentName!.isNotEmpty
                                  ? 'Le debes a $otherParentName'
                                  : 'Debes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                            AppSpacing.v4,
                            Text(
                              fmtMoney(iOwe, 0),
                              style: AppTypography.sans(
                                fontSize: AppTypography.body16,
                                fontWeight: FontWeight.w700,
                                color: iOwe > 0
                                    ? palette.coral
                                    : palette.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (footer != null) ...[
                  AppSpacing.v12,
                  Divider(height: 1, color: palette.outline),
                  AppSpacing.v12,
                  footer!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

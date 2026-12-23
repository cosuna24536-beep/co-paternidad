import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../models/home_summary.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'family_avatar.dart';

/// Sección unificada "Requiere tu atención" ordenada por urgencia.
class HomeAttentionSection extends StatefulWidget {
  final List<HomeAttentionItem> items;
  final Widget? pendingArrangementBanner;
  final Widget? checkinCard;
  final Widget Function(Map<String, dynamic> swap)? swapCardBuilder;
  final void Function(HomeAttentionItem item) onItemAction;
  final int initialLimit;

  const HomeAttentionSection({
    super.key,
    required this.items,
    required this.onItemAction,
    this.pendingArrangementBanner,
    this.checkinCard,
    this.swapCardBuilder,
    this.initialLimit = 3,
  });

  @override
  State<HomeAttentionSection> createState() => _HomeAttentionSectionState();
}

class _HomeAttentionSectionState extends State<HomeAttentionSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    // La propuesta de custodia pendiente ya viene como item ordenado por
    // urgencia; el banner solo va aparte si no hay item (uso antiguo).
    final proposalInList = widget.items.any(
      (i) => i.kind == HomeAttentionKind.custodyProposal,
    );
    final bannerSeparate =
        widget.pendingArrangementBanner != null && !proposalInList;
    final totalCount = widget.items.length + (bannerSeparate ? 1 : 0);

    final Color countBg;
    final Color countFg;
    final Color countBorder;
    if (totalCount == 0) {
      countBg = palette.primarySoft;
      countFg = palette.primary;
      countBorder = palette.primary.withValues(alpha: 0.28);
    } else {
      final hasHigh =
          bannerSeparate ||
          widget.items.any((i) => i.urgency == HomeAttentionUrgency.high);
      countBg = hasHigh ? palette.coralSoft : palette.amberSoft;
      countFg = hasHigh
          ? (isDark ? palette.coral : AppTheme.alertCoralTextLight)
          : (isDark ? palette.amber : AppTheme.warningTextLight);
      countBorder = countFg.withValues(alpha: 0.35);
    }

    final visibleItems = _expanded
        ? widget.items
        : widget.items.take(widget.initialLimit).toList();
    final hasHidden = widget.items.length > widget.initialLimit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Requiere tu atención',
                style: AppTypography.display(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ),
            AppSpacing.h8,
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s4,
              ),
              decoration: BoxDecoration(
                color: countBg,
                borderRadius: AppRadius.br12,
                border: Border.all(color: countBorder),
              ),
              child: Text(
                totalCount == 0
                    ? 'Al día'
                    : '$totalCount pendiente${totalCount == 1 ? '' : 's'}',
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w700,
                  color: countFg,
                ),
              ),
            ),
          ],
        ),
        AppSpacing.v12,
        if (bannerSeparate) ...[
          widget.pendingArrangementBanner!,
          if (widget.checkinCard != null || visibleItems.isNotEmpty)
            AppSpacing.v12,
        ],
        if (widget.checkinCard != null) ...[
          widget.checkinCard!,
          if (visibleItems.isNotEmpty) AppSpacing.v12,
        ],
        if (totalCount == 0 && widget.checkinCard == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
              borderRadius: AppRadius.br16,
              border: Border.all(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: AppRadius.br12,
                  ),
                  child: Icon(
                    PhosphorIconsRegular.checkCircle,
                    color: palette.primary,
                    size: 20,
                  ),
                ),
                AppSpacing.h12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Todo al día',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        'No hay solicitudes ni alertas urgentes por ahora.',
                        style: AppTypography.sans(
                          fontSize: AppTypography.caption12,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        for (var i = 0; i < visibleItems.length; i++) ...[
          if (i > 0) AppSpacing.v8,
          _buildItem(visibleItems[i]),
        ],
        if (hasHidden) ...[
          AppSpacing.v8,
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _expanded = !_expanded);
              },
              icon: Icon(
                _expanded
                    ? PhosphorIconsRegular.caretUp
                    : PhosphorIconsRegular.caretDown,
                size: 16,
                color: palette.primary,
              ),
              label: Text(
                _expanded
                    ? 'Ver menos'
                    : 'Ver todas (${widget.items.length})',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildItem(HomeAttentionItem item) {
    if (item.kind == HomeAttentionKind.custodyProposal &&
        widget.pendingArrangementBanner != null) {
      return widget.pendingArrangementBanner!;
    }
    if (item.kind == HomeAttentionKind.custodySwap &&
        item.swap != null &&
        widget.swapCardBuilder != null) {
      return widget.swapCardBuilder!(item.swap!);
    }
    return HomeUnifiedRequestCard(
      item: item,
      onTap: () => widget.onItemAction(item),
    );
  }
}

/// Tarjeta de solicitud o alerta unificada con acción clara y alto contraste.
class HomeUnifiedRequestCard extends StatelessWidget {
  final HomeAttentionItem item;
  final VoidCallback onTap;

  const HomeUnifiedRequestCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  static IconData _iconFor(HomeAttentionKind kind) => switch (kind) {
    HomeAttentionKind.custodyProposal => PhosphorIconsRegular.calendarCheck,
    HomeAttentionKind.custodySwap => PhosphorIconsRegular.arrowsLeftRight,
    HomeAttentionKind.expenseToApprove => PhosphorIconsRegular.receipt,
    HomeAttentionKind.expensePastDue => PhosphorIconsRegular.warningCircle,
    HomeAttentionKind.expenseOverdue => PhosphorIconsRegular.clock,
    HomeAttentionKind.missingReceipt => PhosphorIconsRegular.fileText,
    HomeAttentionKind.swapTomorrow => PhosphorIconsRegular.arrowsLeftRight,
    HomeAttentionKind.unreadMessages => PhosphorIconsRegular.chatCircleDots,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);

    final Color toneBg;
    final Color toneFg;
    switch (item.urgency) {
      case HomeAttentionUrgency.high:
        toneBg = palette.coralSoft;
        toneFg = isDark ? palette.coral : AppTheme.alertCoralTextLight;
      case HomeAttentionUrgency.medium:
        toneBg = palette.amberSoft;
        toneFg = isDark ? palette.amber : AppTheme.warningTextLight;
      case HomeAttentionUrgency.info:
        toneBg = palette.primarySoft;
        toneFg = palette.primary;
    }

    return Semantics(
      button: true,
      label:
          '${item.badgeLabel}: ${item.title}. ${item.subtitle}.'
          '${item.whenLabel == null ? '' : ' ${item.whenLabel}.'} ${item.actionLabel}',
      child: PressFeedback(
        child: Material(
          color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br16,
            side: BorderSide(color: toneFg.withValues(alpha: 0.35)),
          ),
          child: InkWell(
            borderRadius: AppRadius.br16,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: toneBg,
                            borderRadius: AppRadius.br12,
                          ),
                          child: Icon(_iconFor(item.kind), size: 20, color: toneFg),
                        ),
                        AppSpacing.h12,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: AppSpacing.s8,
                                runSpacing: AppSpacing.s4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.s8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: toneBg,
                                      borderRadius: AppRadius.br12,
                                    ),
                                    child: Text(
                                      item.badgeLabel,
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w700,
                                        color: toneFg,
                                      ),
                                    ),
                                  ),
                                  if (item.meta != null && item.meta!.isNotEmpty)
                                    Text(
                                      item.meta!,
                                      style: AppTypography.mono(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w700,
                                        color: palette.onSurface,
                                      ),
                                    ),
                                ],
                              ),
                              AppSpacing.v4,
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sans(
                                  fontSize: AppTypography.label14,
                                  fontWeight: FontWeight.w700,
                                  color: palette.onSurface,
                                ),
                              ),
                              AppSpacing.v4,
                              Text(
                                item.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sans(
                                  fontSize: AppTypography.caption12,
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                              if (item.whenLabel != null) ...[
                                AppSpacing.v4,
                                Text(
                                  item.whenLabel!,
                                  key: const Key('attention-when'),
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.caption12,
                                    fontWeight: FontWeight.w700,
                                    color: toneFg,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.v8,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          item.actionLabel,
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            fontWeight: FontWeight.w700,
                            color: palette.primary,
                          ),
                        ),
                        AppSpacing.h4,
                        Icon(
                          PhosphorIconsRegular.caretRight,
                          size: 16,
                          color: palette.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Píldora de alerta médica para alergias en Inicio y ficha rápida de hijo/a.
class AllergyAlertBadge extends StatelessWidget {
  final ChildAllergyAlert allergy;

  const AllergyAlertBadge({super.key, required this.allergy});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final severe = allergy.isSevere;

    final bg = severe
        ? (isDark
              ? AppTheme.errorColor.withValues(alpha: 0.22)
              : palette.coralSoft)
        : palette.amberSoft;
    final fg = severe
        ? (isDark ? palette.coral : AppTheme.alertCoralTextLight)
        : (isDark ? palette.amber : AppTheme.warningTextLight);
    final border = severe
        ? AppTheme.errorColor.withValues(alpha: 0.55)
        : palette.amber.withValues(alpha: 0.55);

    final label = severe
        ? 'Alergia: ${allergy.name} (Grave)'
        : 'Alergia: ${allergy.name}';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.br12,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            severe
                ? PhosphorIconsFill.warning
                : PhosphorIconsFill.warningCircle,
            size: 14,
            color: fg,
          ),
          AppSpacing.h4,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta resumen de hijo/a en Inicio con alertas de alergias médicas.
class HomeChildSummaryCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final FamilyAvatarVariant avatarVariant;
  final String heroTag;
  final List<ChildAllergyAlert> allergies;
  final VoidCallback onTap;

  const HomeChildSummaryCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.avatarVariant,
    required this.heroTag,
    required this.allergies,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final hasSevere = allergies.any((a) => a.isSevere);
    final borderColor = hasSevere
        ? AppTheme.errorColor.withValues(alpha: 0.45)
        : (isDark ? AppTheme.outlineDark : AppTheme.outlineLight);

    final shownAllergies = allergies.take(2).toList();
    final remaining = allergies.length - shownAllergies.length;

    return Semantics(
      button: true,
      label:
          '$name, $subtitle. ${allergies.isEmpty ? 'Sin alergias registradas' : 'Alergias: ${allergies.map((a) => a.name).join(', ')}'}',
      child: PressFeedback(
        child: Material(
          color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br24,
            side: BorderSide(color: borderColor),
          ),
          child: InkWell(
            borderRadius: AppRadius.br24,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Hero(
                        tag: heroTag,
                        child: Material(
                          type: MaterialType.transparency,
                          child: FamilyAvatar(
                            variant: avatarVariant,
                            radius: 22,
                          ),
                        ),
                      ),
                      AppSpacing.h12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.display(
                                fontSize: AppTypography.body16,
                                fontWeight: FontWeight.w700,
                                color: palette.onSurface,
                              ),
                            ),
                            AppSpacing.v4,
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: palette.onSurfaceVariant,
                      ),
                    ],
                  ),
                  AppSpacing.v12,
                  if (allergies.isNotEmpty)
                    Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      children: [
                        for (final a in shownAllergies)
                          AllergyAlertBadge(allergy: a),
                        if (remaining > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: AppSpacing.s4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceMuted,
                              borderRadius: AppRadius.br12,
                            ),
                            child: Text(
                              '+$remaining más',
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                fontWeight: FontWeight.w700,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: AppSpacing.s4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.shieldCheck,
                            size: 14,
                            color: palette.onSurfaceVariant,
                          ),
                          AppSpacing.h4,
                          Text(
                            'Sin alergias registradas',
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

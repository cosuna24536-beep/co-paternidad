import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'app_motion_extras.dart';
import 'touchable_scale.dart';

/// Barra flotante tipo píldora: destinos principales y botón central elevado
/// de acciones rápidas. Con reducir movimiento el resaltado no se desliza.
class FloatingDock extends StatelessWidget {
  static const Key centerKey = ValueKey('dock-center');
  static const Key indicatorKey = ValueKey('dock-indicator');

  /// Espacio inferior que el contenido desplazable debe reservar para no quedar
  /// bajo la barra: píldora + botón elevado (88) + margen inferior + respiro.
  static double clearance(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return 88 + (inset > 0 ? inset + AppSpacing.s4 : AppSpacing.s16) + AppSpacing.s16;
  }

  final int selectedIndex;
  final int unread;
  final ValueChanged<int> onSelected;
  final VoidCallback onCenterTap;

  /// Opcional: ancla del boton central para coach marks.
  final GlobalKey? centerTargetKey;

  const FloatingDock({
    super.key,
    this.centerTargetKey,
    required this.selectedIndex,
    required this.unread,
    required this.onSelected,
    required this.onCenterTap,
  });

  static const List<_NavItemData> _items = <_NavItemData>[
    _NavItemData(
      icon: PhosphorIconsRegular.house,
      activeIcon: PhosphorIconsFill.house,
      label: 'Inicio',
    ),
    _NavItemData(
      icon: PhosphorIconsRegular.calendarDots,
      activeIcon: PhosphorIconsFill.calendarDots,
      label: 'Calendario',
    ),
    _NavItemData(
      icon: PhosphorIconsRegular.wallet,
      activeIcon: PhosphorIconsFill.wallet,
      label: 'Gastos',
    ),
    _NavItemData(
      icon: PhosphorIconsRegular.chatCircle,
      activeIcon: PhosphorIconsFill.chatCircle,
      label: 'Mensajes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Píldora flotante azul océano oscuro en claro y superficie Oscuro océano en oscuro.
    final palette = AppTheme.of(context);
    final pillColor = palette.navPill;
    final onPill = isDark ? palette.onSurfaceVariant : Colors.white;
    final inactiveColor = onPill.withValues(alpha: isDark ? 0.85 : 0.72);
    final activeColor = isDark ? palette.primary : Colors.white;
    final accent = palette.accent;
    final pageBg = theme.scaffoldBackgroundColor;

    const pillHeight = 68.0;
    const centerSize = 62.0;
    const centerRing = 4.0;
    const lift = 20.0; // cuanto sobresale el boton central sobre la pildora
    const centerSlot = centerSize + 2 * centerRing + 8;

    // Mitad de los destinos a cada lado: el boton queda en el centro exacto.
    final leftCount = _items.length ~/ 2;
    final disableAnimations = AppMotion.reduced(context);

    Widget buildItem(int index, double itemWidth) {
      final item = _items[index];
      final isSelected = selectedIndex == index;
      final fg = isSelected ? activeColor : inactiveColor;
      final fgDur = disableAnimations ? Duration.zero : AppMotion.navSlide;
      return SizedBox(
        width: itemWidth,
        child: TouchableScale(
          onTap: () => onSelected(index),
          scaleDown: 0.96,
          semanticLabel:
              '${item.label}, pestaña ${index + 1} de ${_items.length}',
          semanticSelected: isSelected,
          child: Container(
            height: pillHeight - 12,
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: (isSelected && !disableAnimations) ? 1.12 : 1.0,
                      duration: disableAnimations
                          ? Duration.zero
                          : AppMotion.navSlide,
                      curve: AppMotion.spring,
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: fg),
                        duration: fgDur,
                        builder: (_, c, _) => Icon(
                          isSelected ? item.activeIcon : item.icon,
                          size: 22,
                          color: c,
                        ),
                      ),
                    ),
                    if (item.label == 'Mensajes')
                      Positioned(
                        top: -6,
                        right: -10,
                        child: IgnorePointer(
                          child: CountBadge(
                            count: unread,
                            color: theme.colorScheme.error,
                            textColor: theme.colorScheme.onError,
                          ),
                        ),
                      ),
                  ],
                ),
                AppSpacing.v4,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: fg),
                    duration: fgDur,
                    builder: (_, c, _) => Text(
                      item.label,
                      maxLines: 1,
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: c,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s16,
        0,
        AppSpacing.s16,
        bottomInset > 0 ? bottomInset + AppSpacing.s4 : AppSpacing.s16,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Todos los destinos con el mismo ancho; el boton central queda en el
          // hueco entre el ultimo destino izquierdo y el primero derecho.
          const pillPad = AppSpacing.s8;
          final itemWidth =
              (constraints.maxWidth - 2 * pillPad - centerSlot) / _items.length;
          final centerLeft =
              pillPad +
              leftCount * itemWidth +
              (centerSlot - (centerSize + 2 * centerRing)) / 2;
          return SizedBox(
            height: pillHeight + lift,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: pillHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: pillColor,
                      borderRadius: BorderRadius.circular(pillHeight / 2),
                      border: isDark
                          ? Border.all(color: AppTheme.outlineDark, width: 1)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.45 : 0.22,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: pillPad),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Resaltado unico que se desliza al destino activo.
                          AnimatedPositioned(
                            key: indicatorKey,
                            duration: disableAnimations
                                ? Duration.zero
                                : AppMotion.navSlide,
                            curve: Curves.easeOutCubic,
                            left:
                                selectedIndex * itemWidth +
                                (selectedIndex >= leftCount ? centerSlot : 0) +
                                2,
                            width: itemWidth - 4,
                            top: 6,
                            bottom: 6,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: activeColor.withValues(alpha: 0.16),
                                borderRadius: AppRadius.br16,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < leftCount; i++)
                                buildItem(i, itemWidth),
                              const SizedBox(width: centerSlot),
                              for (var i = leftCount; i < _items.length; i++)
                                buildItem(i, itemWidth),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: centerLeft,
                  child: KeyedSubtree(
                    key: centerTargetKey,
                    child: TouchableScale(
                    key: centerKey,
                    onTap: onCenterTap,
                    scaleDown: 0.94,
                    semanticLabel: 'Registrar gasto, evento o mensaje',
                    child: Container(
                      width: centerSize + 2 * centerRing,
                      height: centerSize + 2 * centerRing,
                      padding: const EdgeInsets.all(centerRing),
                      decoration: BoxDecoration(
                        color: pageBg,
                        shape: BoxShape.circle,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(
                                alpha: isDark ? 0.45 : 0.35,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          PhosphorIconsBold.plus,
                          size: 28,
                          color: AppTheme.onColor(accent),
                        ),
                      ),
                    ),
                  ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

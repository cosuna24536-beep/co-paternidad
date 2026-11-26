import 'dart:async';
import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import '../app_features.dart';
import '../theme/app_theme.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/quick_actions_sheet.dart';
import '../widgets/touchable_scale.dart';
import 'dashboard_screen.dart';
import 'calendar_screen.dart';
import 'expenses_screen.dart';
import 'ai_chat_screen.dart';
import 'messages_screen.dart';
import 'p2p_chat_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static const int calendarTab = 1;
  static const int expensesTab = 2;
  static const int aiTab = 3;
  static const int messagesTab = aiFeatureEnabled ? 4 : 3;

  /// Oculta la barra flotante mientras hay un detalle abierto sobre un destino
  /// sin cambiar de ruta (p. ej. el detalle de gasto).
  static final ValueNotifier<bool> dockHidden = ValueNotifier<bool>(false);

  static _MainScreenState? _current;

  /// Cambia a la pestaña indicada si `MainScreen` está montada. Desde una
  /// pantalla apilada regresa primero a `MainScreen` (restaura la barra).
  static bool switchTab(BuildContext context, int index) {
    if (index < 0 || index >= _MainScreenState._screens.length) return false;
    var state = context.findAncestorStateOfType<_MainScreenState>();
    if (state == null) {
      state = _current;
      if (state == null) return false;
      final home = ModalRoute.of(state.context);
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);
    }
    state._onItemTapped(index);
    return true;
  }

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  int _unread = 0;
  bool _trialToastShown = false;
  StreamSubscription<void>? _chatPushSub;

  @override
  void initState() {
    super.initState();
    MainScreen._current = this;
    WidgetsBinding.instance.addObserver(this);
    _chatPushSub = NotificationService().chatPushes.stream.listen(
      (_) => _refreshUnread(),
    );
    _refreshUnread();
    _maybeShowTrialToast();
  }

  @override
  void dispose() {
    if (MainScreen._current == this) MainScreen._current = null;
    WidgetsBinding.instance.removeObserver(this);
    _chatPushSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    try {
      final u = await familyService.fetchChatUnread();
      final count = u?.count ?? 0;
      if (mounted && count != _unread) setState(() => _unread = count);
    } catch (_) {}
  }

  /// Toast de progreso de la prueba (dia X de 7); conecta con el recordatorio del Dia 5.
  Future<void> _maybeShowTrialToast() async {
    try {
      final sub = await familyService.fetchSubscription();
      if (!mounted || sub == null || _trialToastShown) return;
      final left = sub.trialDaysLeft;
      if (!sub.isTrialing || left <= 0) return;
      _trialToastShown = true;
      final day = (7 - left + 1).clamp(1, 7);
      showProgressToast(
        context,
        message:
            'Prueba gratis: día $day de 7. Te avisamos 2 días antes del cobro.',
        icon: Icons.hourglass_top_rounded,
        duration: const Duration(seconds: 6),
        staticProgress: day / 7,
      );
    } catch (_) {}
  }

  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    CalendarScreen(),
    ExpensesScreen(),
    if (aiFeatureEnabled) AiChatScreen(),
    MessagesScreen(),
  ];

  void _onItemTapped(int index) {
    if (index < 0 || index >= _screens.length) return;
    if (_selectedIndex == index) return;
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
    _refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = constraints.maxWidth >= 720;

        final reduced = AppMotion.reduced(context);
        final bodyContent = PageTransitionSwitcher(
          duration: reduced ? AppMotion.reducedFade : AppMotion.screen,
          reverse: _selectedIndex < _previousIndex,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
            if (reduced) {
              return FadeTransition(
                opacity: primaryAnimation,
                child: child,
              );
            }
            return SharedAxisTransition(
              animation: primaryAnimation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              fillColor: theme.scaffoldBackgroundColor,
              child: child,
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: _screens[_selectedIndex],
          ),
        );

        if (isWideScreen) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Row(
              children: [
                _buildNavigationRail(context),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: theme.brightness == Brightness.dark
                      ? AppTheme.outlineDark
                      : AppTheme.outlineLight,
                ),
                Expanded(child: bodyContent),
              ],
            ),
          );
        }

        return Scaffold(
          extendBody: true,
          backgroundColor: theme.scaffoldBackgroundColor,
          body: bodyContent,
          bottomNavigationBar: ValueListenableBuilder<bool>(
            valueListenable: MainScreen.dockHidden,
            builder: (context, hidden, _) => Visibility(
              visible: !hidden,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: _buildFloatingDock(context),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationRail(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = isDark ? AppTheme.primaryDark : AppTheme.primaryLight;
    final inactiveColor = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;

    return NavigationRail(
      backgroundColor: isDark ? AppTheme.surfaceElevatedDark : Colors.white,
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onItemTapped,
      labelType: NavigationRailLabelType.all,
      selectedLabelTextStyle: TextStyle(
        color: activeColor,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: inactiveColor,
        fontWeight: FontWeight.w500,
        fontSize: 12,
      ),
      selectedIconTheme: IconThemeData(color: activeColor, size: 24),
      unselectedIconTheme: IconThemeData(color: inactiveColor, size: 24),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: FloatingActionButton(
          heroTag: null,
          tooltip: 'Registrar gasto, evento o mensaje',
          onPressed: _openQuickActions,
          child: const Icon(Icons.receipt_long_rounded),
        ),
      ),
      destinations: [
        const NavigationRailDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: Text('Inicio'),
        ),
        const NavigationRailDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month_rounded),
          label: Text('Calendario'),
        ),
        const NavigationRailDestination(
          icon: Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: Icon(Icons.account_balance_wallet_rounded),
          label: Text('Gastos'),
        ),
        if (aiFeatureEnabled)
          const NavigationRailDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy_rounded),
            label: Text('IA'),
          ),
        const NavigationRailDestination(
          icon: Icon(Icons.chat_bubble_outline_rounded),
          selectedIcon: Icon(Icons.chat_bubble_rounded),
          label: Text('Mensajes'),
        ),
      ],
    );
  }

  /// Accion principal: hoja de acciones rapidas.
  Future<void> _openQuickActions() async {
    final action = await showQuickActionsSheet(context);
    if (!mounted || action == null) return;
    switch (action) {
      case MainQuickAction.expense:
        _goAndRun(
          MainScreen.expensesTab,
          () => ExpensesScreen.openAddExpense?.call(),
        );
      case MainQuickAction.event:
        _goAndRun(
          MainScreen.calendarTab,
          () => CalendarScreen.openAddEvent?.call(),
        );
      case MainQuickAction.message:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const P2pChatScreen()));
        if (mounted) _refreshUnread();
    }
  }

  void _goAndRun(int tab, VoidCallback run) {
    _onItemTapped(tab);
    // La pestana se monta en el siguiente frame y registra su hook en initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) run();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Widget _buildFloatingDock(BuildContext context) {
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

    final navItems = <_NavItemData>[
      const _NavItemData(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Inicio',
      ),
      const _NavItemData(
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month_rounded,
        label: 'Calendario',
      ),
      const _NavItemData(
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        label: 'Gastos',
      ),
      if (aiFeatureEnabled)
        const _NavItemData(
          icon: Icons.smart_toy_outlined,
          activeIcon: Icons.smart_toy_rounded,
          label: 'IA',
        ),
      const _NavItemData(
        icon: Icons.chat_bubble_outline_rounded,
        activeIcon: Icons.chat_bubble_rounded,
        label: 'Mensajes',
      ),
    ];
    // Dos destinos a la izquierda del boton central y el resto a la derecha.
    const leftCount = 2;
    final disableAnimations = AppMotion.reduced(context);

    Widget buildItem(int index, double itemWidth) {
      final item = navItems[index];
      final isSelected = _selectedIndex == index;
      final fg = isSelected ? activeColor : inactiveColor;
      final fgDur = disableAnimations ? Duration.zero : AppMotion.navSlide;
      return SizedBox(
        width: itemWidth,
        child: TouchableScale(
          onTap: () => _onItemTapped(index),
          scaleDown: 0.96,
          semanticLabel:
              '${item.label}, pestaña ${index + 1} de ${navItems.length}',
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
                            count: _unread,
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
              (constraints.maxWidth - 2 * pillPad - centerSlot) /
              navItems.length;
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
                            duration: disableAnimations
                                ? Duration.zero
                                : AppMotion.navSlide,
                            curve: Curves.easeOutCubic,
                            left:
                                _selectedIndex * itemWidth +
                                (_selectedIndex >= leftCount ? centerSlot : 0) +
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
                              for (var i = leftCount; i < navItems.length; i++)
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
                  child: TouchableScale(
                    onTap: _openQuickActions,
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
                              color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 28,
                          color: AppTheme.onColor(accent),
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

import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import '../app_features.dart';
import '../theme/app_theme.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/touchable_scale.dart';
import 'dashboard_screen.dart';
import 'calendar_screen.dart';
import 'expenses_screen.dart';
import 'ai_chat_screen.dart';
import 'messages_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  /// Cambia a la pestaña indicada si `MainScreen` está en el árbol actual.
  static bool switchTab(BuildContext context, int index) {
    if (index < 0 || index >= _MainScreenState._screens.length) return false;
    final state = context.findAncestorStateOfType<_MainScreenState>();
    if (state != null) {
      state._onItemTapped(index);
      return true;
    }
    return false;
  }

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  /// Sondeo ligero del conteo de no leídos, solo con la app en primer plano
  /// (el servidor no envía push al llegar un mensaje del chat).
  static const Duration _unreadPollEvery = Duration(seconds: 20);

  int _selectedIndex = 0;
  int _previousIndex = 0;
  int _unread = 0;
  bool _trialToastShown = false;
  Timer? _unreadTimer;
  StreamSubscription<void>? _chatPushSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chatPushSub = NotificationService().chatPushes.stream.listen((_) => _refreshUnread());
    _refreshUnread();
    _startUnreadPolling();
    _maybeShowTrialToast();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unreadTimer?.cancel();
    _chatPushSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUnread();
      _startUnreadPolling();
    } else {
      _unreadTimer?.cancel();
      _unreadTimer = null;
    }
  }

  void _startUnreadPolling() {
    _unreadTimer?.cancel();
    _unreadTimer = Timer.periodic(_unreadPollEvery, (_) => _refreshUnread());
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
        message: 'Prueba gratis: día $day de 7. Te avisamos 2 días antes del cobro.',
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

        final bodyContent = PageTransitionSwitcher(
          duration: AppMotion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          reverse: _selectedIndex < _previousIndex,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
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
                      ? const Color(0xFF2B303A)
                      : const Color(0xFFE5E7EB),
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
          bottomNavigationBar: _buildFloatingDock(context),
        );
      },
    );
  }

  Widget _buildNavigationRail(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = isDark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF1D4ED8);
    final inactiveColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    return NavigationRail(
      backgroundColor: isDark ? const Color(0xFF1C1E22) : Colors.white,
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
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF242830) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.favorite_rounded,
            color: Color(0xFF3B82F6),
            size: 22,
          ),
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

  Widget _buildFloatingDock(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final inactiveColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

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

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s12,
        0,
        AppSpacing.s12,
        bottomInset > 0 ? bottomInset + AppSpacing.s4 : AppSpacing.s12,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.br24,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.s8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xF21C1E22) : const Color(0xF8FFFFFF),
              borderRadius: AppRadius.br24,
              border: Border.all(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                width: 1.0,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final disableAnimations = AppMotion.reduced(context);
                final slot = box.maxWidth / navItems.length;
                final primary = theme.colorScheme.primary;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: disableAnimations
                          ? Duration.zero
                          : AppMotion.navSlide,
                      curve: AppMotion.spring,
                      left: slot * _selectedIndex,
                      top: 0,
                      bottom: 0,
                      width: slot,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.18),
                          borderRadius: AppRadius.br16,
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(navItems.length, (index) {
                        final item = navItems[index];
                        final isSelected = _selectedIndex == index;
                        final itemFgColor = isSelected
                            ? primary
                            : inactiveColor;
                        return Expanded(
                          child: TouchableScale(
                            onTap: () => _onItemTapped(index),
                            scaleDown: 0.96,
                            semanticLabel:
                                '${item.label}, pestaña ${index + 1} de ${navItems.length}',
                            semanticSelected: isSelected,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: 48,
                                minWidth: 48,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.s8,
                                  horizontal: AppSpacing.s4,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                    AnimatedScale(
                                      scale: (isSelected && !disableAnimations)
                                          ? 1.18
                                          : 1.0,
                                      duration: disableAnimations
                                          ? Duration.zero
                                          : AppMotion.navSlide,
                                      curve: AppMotion.spring,
                                      child: TweenAnimationBuilder<Color?>(
                                        tween: ColorTween(end: itemFgColor),
                                        duration: disableAnimations
                                            ? Duration.zero
                                            : const Duration(milliseconds: 200),
                                        builder: (context, c, _) => Icon(
                                          isSelected
                                              ? item.activeIcon
                                              : item.icon,
                                          size: 20,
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
                                                textColor:
                                                    theme.colorScheme.onError,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    AppSpacing.v4,
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        style: AppTypography.sans(
                                          fontSize: AppTypography.caption12,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: itemFgColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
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

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import '../theme/app_theme.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/floating_dock.dart';
import '../widgets/quick_actions_sheet.dart';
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
  static const int messagesTab = 3;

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

  /// IA no es destino de la barra: se abre como pantalla apilada (sin barra)
  /// y al regresar la barra vuelve.
  static Future<void> openAi(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const AiChatScreen()));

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
              child: FloatingDock(
                selectedIndex: _selectedIndex,
                unread: _unread,
                onSelected: _onItemTapped,
                onCenterTap: _openQuickActions,
              ),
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
}

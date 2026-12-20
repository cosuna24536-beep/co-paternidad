import '../demo/demo_mode.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import '../services/deep_link_service.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/coach_mark.dart';
import '../widgets/floating_dock.dart';
import '../widgets/quick_actions_sheet.dart';
import 'dashboard_screen.dart';
import 'calendar_screen.dart';
import 'expenses_screen.dart';
import 'family_setup_screen.dart';
import 'ai_chat_screen.dart';
import 'messages_screen.dart';
import 'p2p_chat_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    @visibleForTesting this.screensOverride,
    @visibleForTesting this.onExitApp,
    @visibleForTesting this.nowProvider,
  });

  static const int calendarTab = 1;
  static const int expensesTab = 2;
  static const int messagesTab = 3;

  static const String exitPromptMessage = 'Pulsa de nuevo para salir';
  static const Duration exitConfirmWindow = Duration(seconds: 2);

  final List<Widget>? screensOverride;
  final Future<void> Function()? onExitApp;
  final DateTime Function()? nowProvider;

  static _MainScreenState? _current;

  /// Cambia a la pestaña indicada si `MainScreen` está montada. Desde una
  /// pantalla apilada regresa primero a `MainScreen` (restaura la barra).
  static bool switchTab(BuildContext context, int index) {
    if (index < 0) return false;
    var state = context.findAncestorStateOfType<_MainScreenState>();
    if (state == null) {
      state = _current;
      if (state == null) return false;
      if (index >= state._effectiveScreens.length) return false;
      final home = ModalRoute.of(state.context);
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);
    } else if (index >= state._effectiveScreens.length) {
      return false;
    }
    state._onItemTapped(index);
    return true;
  }

  /// IA no es destino de la barra: se abre como pantalla apilada (sin barra)
  /// y al regresar la barra vuelve.
  static Future<void> openAi(BuildContext context) async {
    if (DemoMode.instance.gate('ai')) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AiChatScreen()));
  }

  /// Cambia a Calendario y abre directamente el formulario de nuevo evento.
  static bool openNewEvent(BuildContext context) {
    final state = context.findAncestorStateOfType<_MainScreenState>() ?? _current;
    if (state == null) return false;
    if (state != context.findAncestorStateOfType<_MainScreenState>()) {
      final home = ModalRoute.of(state.context);
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);
    }
    state._goAndRun(calendarTab, () => CalendarScreen.openAddEvent?.call());
    return true;
  }

  /// Cambia a Gastos y abre directamente el formulario de nuevo gasto.
  static bool openNewExpense(BuildContext context) {
    final state = context.findAncestorStateOfType<_MainScreenState>() ?? _current;
    if (state == null) return false;
    if (state != context.findAncestorStateOfType<_MainScreenState>()) {
      final home = ModalRoute.of(state.context);
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);
    }
    state._goAndRun(expensesTab, () => ExpensesScreen.openAddExpense?.call());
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
  final List<int> _tabHistory = <int>[];
  DateTime? _lastBackPressedAt;
  VoidCallback? _closeExitToast;
  final GlobalKey _dockCenterKey = GlobalKey(debugLabel: 'coach-dock-center');

  List<Widget> get _effectiveScreens => widget.screensOverride ?? _screens;

  @override
  void initState() {
    super.initState();
    MainScreen._current = this;
    WidgetsBinding.instance.addObserver(this);
    if (widget.screensOverride == null) {
      _chatPushSub = NotificationService().chatPushes.stream.listen(
        (_) => _refreshUnread(),
      );
      _refreshUnread();
      _maybeShowTrialToast();
      _consumeColdInviteLink();
    }
  }

  void _consumeColdInviteLink() {
    if (DemoMode.instance.active) return;
    final pendingCode = deepLinkService.pendingInviteCode.value;
    if (pendingCode == null || pendingCode.trim().isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final code = deepLinkService.pendingInviteCode.value;
      if (code == null || code.trim().isEmpty) return;
      deepLinkService.consumePendingCode();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              FamilySetupScreen(isDismissible: true, initialCode: code),
        ),
      );
    });
  }

  @override
  void dispose() {
    _dismissExitToast();
    if (MainScreen._current == this) MainScreen._current = null;
    WidgetsBinding.instance.removeObserver(this);
    _chatPushSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.screensOverride == null) {
      _refreshUnread();
    }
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
        icon: PhosphorIconsRegular.hourglass,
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

  void _dismissExitToast() {
    _closeExitToast?.call();
    _closeExitToast = null;
  }

  void _showExitToast() {
    _dismissExitToast();
    HapticFeedback.selectionClick();
    _closeExitToast = showProgressToast(
      context,
      message: MainScreen.exitPromptMessage,
      icon: PhosphorIconsRegular.signOut,
      duration: MainScreen.exitConfirmWindow,
    );
  }

  void _onItemTapped(int index) => _selectTab(index, recordHistory: true);

  void _selectTab(int index, {required bool recordHistory}) {
    if (index < 0 || index >= _effectiveScreens.length) return;
    if (_selectedIndex == index) return;
    _lastBackPressedAt = null;
    _dismissExitToast();
    if (recordHistory) {
      if (index == 0) {
        _tabHistory.clear();
      } else {
        _tabHistory.remove(index);
        _tabHistory.remove(_selectedIndex);
        _tabHistory.add(_selectedIndex);
      }
    }
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
    if (widget.screensOverride == null) {
      _refreshUnread();
      _scheduleCoachMark(index);
    }
  }

  static const Map<int, (String, String)> _coachBySection = {
    MainScreen.calendarTab: (
      CoachMarks.calendar,
      'Toca + para programar un evento o una visita y verlo aquí.',
    ),
    MainScreen.expensesTab: (
      CoachMarks.expenses,
      'Toca + para registrar un gasto y repartirlo entre ambos.',
    ),
    MainScreen.messagesTab: (
      CoachMarks.messages,
      'Toca + para escribir un mensaje con tono tranquilo.',
    ),
  };

  /// Coach mark de primera visita: una vez por seccion. Espera a que la
  /// pestana cargue para saber si muestra su propio empty state.
  void _scheduleCoachMark(int index) {
    final coach = _coachBySection[index];
    if (coach == null) return;
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      if (!mounted || _selectedIndex != index) return;
      await CoachMarks.maybeShow(
        context,
        section: coach.$1,
        message: coach.$2,
        // En pantallas anchas no hay dock: tarjeta centrada sin foco.
        targetKey: MediaQuery.sizeOf(context).width >= 720
            ? null
            : _dockCenterKey,
      );
    });
  }

  void _handleSystemBack() {
    if (_selectedIndex != 0) {
      final target = _tabHistory.isNotEmpty ? _tabHistory.removeLast() : 0;
      _selectTab(target, recordHistory: false);
      return;
    }

    final now = (widget.nowProvider ?? DateTime.now)();
    if (_lastBackPressedAt != null &&
        now.difference(_lastBackPressedAt!) <= MainScreen.exitConfirmWindow) {
      _lastBackPressedAt = null;
      _dismissExitToast();
      final exitApp = widget.onExitApp ?? SystemNavigator.pop;
      unawaited(exitApp());
      return;
    }

    _lastBackPressedAt = now;
    _showExitToast();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: LayoutBuilder(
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
              child: _effectiveScreens[_selectedIndex],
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
            bottomNavigationBar: FloatingDock(
              centerTargetKey: _dockCenterKey,
              selectedIndex: _selectedIndex,
              unread: _unread,
              onSelected: _onItemTapped,
              onCenterTap: _openQuickActions,
            ),
          );
        },
      ),
      ),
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
          child: const Icon(PhosphorIconsBold.plus),
        ),
      ),
      destinations: [
        const NavigationRailDestination(
          icon: Icon(PhosphorIconsRegular.house),
          selectedIcon: Icon(PhosphorIconsFill.house),
          label: Text('Inicio'),
        ),
        const NavigationRailDestination(
          icon: Icon(PhosphorIconsRegular.calendarDots),
          selectedIcon: Icon(PhosphorIconsFill.calendarDots),
          label: Text('Calendario'),
        ),
        const NavigationRailDestination(
          icon: Icon(PhosphorIconsRegular.wallet),
          selectedIcon: Icon(PhosphorIconsFill.wallet),
          label: Text('Gastos'),
        ),
        const NavigationRailDestination(
          icon: Icon(PhosphorIconsRegular.chatCircle),
          selectedIcon: Icon(PhosphorIconsFill.chatCircle),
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
    // La pestaña se monta en el siguiente frame y registra su hook en initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run();
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
}

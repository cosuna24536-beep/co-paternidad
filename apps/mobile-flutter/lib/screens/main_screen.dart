import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app_features.dart';
import '../widgets/touchable_scale.dart';
import 'dashboard_screen.dart';
import 'calendar_screen.dart';
import 'expenses_screen.dart';
import 'diary_screen.dart';
import 'medical_record_screen.dart';
import 'ai_chat_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  /// Cambia a la pestaña indicada si `MainScreen` está en el árbol actual.
  static bool switchTab(BuildContext context, int index) {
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

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _tabFadeController;
  late final Animation<double> _tabFadeAnimation;

  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    CalendarScreen(),
    ExpensesScreen(),
    DiaryScreen(),
    MedicalRecordScreen(),
    if (aiFeatureEnabled) AiChatScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _tabFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
      value: 1.0,
    );
    _tabFadeAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _tabFadeController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _tabFadeController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      _tabFadeController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: FadeTransition(
        opacity: _tabFadeAnimation,
        child: IndexedStack(
          index: _selectedIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: _buildFloatingDock(context),
    );
  }

  Widget _buildFloatingDock(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activeColor = isDark ? const Color(0xFF6FA8FF) : const Color(0xFF163B68);
    final inactiveColor = isDark ? const Color(0xFF8C9BB0) : const Color(0xFF687385);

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
      const _NavItemData(
        icon: Icons.auto_stories_outlined,
        activeIcon: Icons.auto_stories_rounded,
        label: 'Diario',
      ),
      const _NavItemData(
        icon: Icons.medical_services_outlined,
        activeIcon: Icons.medical_services_rounded,
        label: 'Salud',
      ),
      if (aiFeatureEnabled)
        const _NavItemData(
          icon: Icons.smart_toy_outlined,
          activeIcon: Icons.smart_toy_rounded,
          label: 'IA',
        ),
    ];

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset > 0 ? bottomInset + 4 : 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xEB131A26)
                  : const Color(0xF5FFFFFF),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF233044)
                    : const Color(0xFFE4E0D8),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.45)
                      : const Color(0xFF111622).withValues(alpha: 0.07),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (index) {
                final item = navItems[index];
                final isSelected = _selectedIndex == index;
                final disableAnimations = MediaQuery.disableAnimationsOf(context);

                return Expanded(
                  child: TouchableScale(
                    onTap: () => _onItemTapped(index),
                    scaleDown: 0.94,
                    semanticLabel: '${item.label}, pestaña ${index + 1} de ${navItems.length}',
                    semanticSelected: isSelected,
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark
                                ? const Color(0xFF1D2C42)
                                : const Color(0xFFEFECE6))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 21,
                            color: isSelected ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                color: isSelected ? activeColor : inactiveColor,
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

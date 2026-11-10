import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_features.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';
import 'activity_center_screen.dart';
import 'ai_chat_screen.dart';
import 'calendar_screen.dart';
import 'custody_setup_screen.dart';
import 'diary_screen.dart';
import 'expenses_screen.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';
import 'medical_record_screen.dart';
import 'messages_screen.dart';
import 'school_screen.dart';
import 'settings_screen.dart';
import 'vault_screen.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/custody_banner.dart';
import '../widgets/custody_swap_card.dart';
import '../widgets/custody_checkin_card.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../theme/app_theme.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/touchable_scale.dart';
import '../services/theme_service.dart';
import '../models/subscription.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _nextEvents = [];
  List<Map<String, dynamic>> _children = [];
  Map<String, dynamic>? _balance;
  Map<String, dynamic>? _custodyData;
  List<dynamic> _custodySwaps = [];
  bool _checkinEnabled = false;
  bool _hasFamily = false;
  bool _isLoading = true;
  int _selectedWeekDayOffset = 0;
  bool _isBalanceMasked = false;
  int _selectedChildIndex = 0;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _silentReloadData();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentReloadData() async {
    final familyId = authService.activeFamilyId;
    if (familyId == null) return;
    try {
      final results = await Future.wait([
        familyService.fetchEvents(),
        familyService.fetchChildren(),
        familyService.fetchExpensesBalance(),
        familyService.fetchCustody(),
        familyService.fetchCustodySwaps(),
        familyService.fetchCheckinSettings(),
      ]);
      if (!mounted) return;
      setState(() {
        _nextEvents = results[0] as List<dynamic>? ?? [];
        _children = results[1] as List<Map<String, dynamic>>? ?? [];
        _balance = results[2] as Map<String, dynamic>?;
        _custodyData = results[3] as Map<String, dynamic>?;
        _custodySwaps = results[4] as List<dynamic>? ?? [];
        _checkinEnabled = results[5] is bool
            ? results[5] as bool
            : (results[5] as Map<String, dynamic>?)?['enabled'] == true;
      });
    } catch (_) {}
  }

  Future<void> _loadData() async {
    final familyId = authService.activeFamilyId;
    setState(() {
      _hasFamily = familyId != null;
      _isLoading = true;
    });

    if (familyId == null) {
      setState(() {
        _nextEvents = [];
        _children = [];
        _balance = null;
        _custodyData = null;
        _custodySwaps = [];
        _checkinEnabled = false;
        _isLoading = false;
      });
      return;
    }

    try {
      final results = await Future.wait([
        familyService.fetchEvents(),
        familyService.fetchChildren(),
        familyService.fetchExpensesBalance(),
        familyService.fetchCustody(),
        familyService.fetchCustodySwaps(),
        familyService.fetchCheckinSettings(),
      ]);

      if (!mounted) return;
      setState(() {
        _nextEvents = results[0] as List<dynamic>? ?? [];
        _children = results[1] as List<Map<String, dynamic>>? ?? [];
        _balance = results[2] as Map<String, dynamic>?;
        _custodyData = results[3] as Map<String, dynamic>?;
        _custodySwaps = results[4] as List<dynamic>? ?? [];
        _checkinEnabled = results[5] is bool
            ? results[5] as bool
            : (results[5] as Map<String, dynamic>?)?['enabled'] == true;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error cargando datos del dashboard: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _showProfileDialog(BuildContext context) {
    final user = authService.currentUser;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Perfil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                child: Text(
                  user?.displayName.isNotEmpty == true
                      ? user!.displayName[0].toUpperCase()
                      : 'U',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user?.displayName ?? 'Usuario',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user?.email ?? '',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 10),
              FutureBuilder<Subscription?>(
                future: familyService.fetchSubscription(),
                builder: (context, snapshot) {
                  final sub = snapshot.data;
                  final planName = sub?.planDisplayName ?? 'Plan Gratuito';
                  final isTrial = sub?.isTrialing ?? false;
                  final hasPlus = sub?.hasAiAccess ?? false;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (hasPlus || isTrial)
                          ? const Color(0xFFF3E8FF)
                          : const Color(0xFFEBF3FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (hasPlus || isTrial)
                            ? const Color(0xFFD8B4FE)
                            : const Color(0xFFBFDBFE),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (hasPlus || isTrial)
                              ? Icons.auto_awesome
                              : Icons.workspace_premium,
                          size: 15,
                          color: (hasPlus || isTrial)
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF0058BE),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          planName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: (hasPlus || isTrial)
                                ? const Color(0xFF7C3AED)
                                : const Color(0xFF0058BE),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    themeService.isDarkMode
                        ? Icons.dark_mode
                        : Icons.light_mode,
                    size: 16,
                    color: themeService.isDarkMode
                        ? Colors.amber
                        : const Color(0xFF0058BE),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Tema de la app:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.wb_sunny_outlined, size: 16),
                    label: Text('Claro', style: TextStyle(fontSize: 11)),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.nightlight_round, size: 16),
                    label: Text('Oscuro', style: TextStyle(fontSize: 11)),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto, size: 16),
                    label: Text('Auto', style: TextStyle(fontSize: 11)),
                  ),
                ],
                selected: {themeService.themeMode},
                onSelectionChanged: (newSelection) {
                  HapticFeedback.lightImpact();
                  themeService.setThemeMode(newSelection.first);
                  (context as Element).markNeedsBuild();
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0058BE),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.settings, size: 18),
                  label: const Text(
                    'Ajustes de Familia',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
            ),
            onPressed: () async {
              Navigator.of(context).pop();
              // Usar el context de la pantalla o rootNavigatorKey asegurará que no se pierda la sesión
              await showLogoutConfirmationDialog(context);
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final firstName = user?.displayName.split(' ').first ?? 'Usuario';
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U';
    final theyOwe = (_balance?['theyOwe'] as num?)?.toDouble() ?? 0;
    final iOwe = (_balance?['iOwe'] as num?)?.toDouble() ?? 0;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    18,
                    18,
                    bottomInset > 0 ? bottomInset + 100 : 100,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(context, initial),
                      const SizedBox(height: 20),
                      Text(
                        _formatTodayEditorialHeader().toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF575E68),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Hola, $firstName',
                        style: AppTheme.displaySerif(
                          fontSize: 31,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildHeroCard(context, theyOwe, iOwe),
                      if (_hasFamily) ...[
                        if ((_custodyData?['arrangement'] as Map<String, dynamic>?)?['status'] != 'active')
                          CustodyBanner(
                            arrangement: _custodyData?['arrangement'] as Map<String, dynamic>?,
                            onRefresh: _loadData,
                          ),
                        if (_custodySwaps.any((s) => s['status'] == 'pending')) ...[
                          const SizedBox(height: 14),
                          _buildSectionHeader(
                            'Intercambio de días pendiente',
                            'Responde o revisa los cambios de turno propuestos',
                          ),
                          const SizedBox(height: 8),
                          ..._custodySwaps
                              .where((s) => s['status'] == 'pending')
                              .map((swap) => CustodySwapCard(
                                    swap: swap as Map<String, dynamic>,
                                    currentUserId: familyService.currentUserId,
                                    onActionCompleted: _loadData,
                                  )),
                        ],
                        if (_checkinEnabled) ...[
                          const SizedBox(height: 14),
                          CustodyCheckinCard(
                            currentUserId: familyService.currentUserId,
                            onCheckinUpdated: _loadData,
                          ),
                        ],
                      ],
                      const SizedBox(height: 16),
                      _buildChildrenRow(),
                      const SizedBox(height: 26),
                      _buildSectionHeader(
                        'Módulos familiares',
                        'Acceso directo a acuerdos, bitácoras y registros',
                      ),
                      const SizedBox(height: 12),
                      _buildActionGrid(context),
                      const SizedBox(height: 28),
                      _buildSectionHeader(
                        'Próximo evento',
                        'Lo que sigue para tu familia',
                      ),
                      const SizedBox(height: 14),
                      if (_isLoading)
                        const ShimmerListCard()
                      else if (!_hasFamily)
                        _buildNoFamilyCard()
                      else if (_nextEvents.isEmpty)
                        _buildEmptyEventCard()
                      else
                        _buildNextEventCard(_nextEvents.first),
                      const SizedBox(height: 28),
                      _buildSectionHeader(
                        'Estado del hogar',
                        'Señales rápidas para operar sin fricción',
                      ),
                      const SizedBox(height: 14),
                      _buildInsightRow(theyOwe, iOwe),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTodayEditorialHeader() {
    const weekdays = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    const months = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]}, ${now.day} de ${months[now.month - 1]}';
  }

  String _custodyTypeTitle(String type) {
    switch (type) {
      case 'alternating_weeks':
        return 'Semanas Alternas';
      case 'fixed_days':
        return 'Días Fijos';
      case '5_2_2_5':
        return 'Régimen 5-2-2-5';
      case 'custom':
        return 'Personalizado';
      case 'flexible':
        return 'Acuerdo Flexible';
      default:
        return 'Acuerdo Activo';
    }
  }

  Widget _buildTopBar(BuildContext context, String initial) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Image.asset(
            'assets/images/logo.png',
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'CoParenting MX',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  FutureBuilder<Subscription?>(
                    future: familyService.fetchSubscription(),
                    builder: (context, snapshot) {
                      final sub = snapshot.data;
                      if (sub == null) return const SizedBox.shrink();
                      final isPlus = sub.hasAiAccess;
                      final isTrial = sub.isTrialing;
                      return Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (isPlus || isTrial)
                              ? theme.colorScheme.secondaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: (isPlus || isTrial)
                                ? theme.colorScheme.secondary.withValues(alpha: 0.3)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        child: Text(
                          isTrial ? 'TRIAL' : (isPlus ? 'PLUS' : 'BASE'),
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: (isPlus || isTrial)
                                ? theme.colorScheme.onSecondaryContainer
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _hasFamily
                          ? theme.colorScheme.secondary
                          : theme.colorScheme.tertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      _hasFamily
                          ? 'Hogar sincronizado · ${_children.length} ${_children.length == 1 ? "hijo" : "hijos"}'
                          : 'Configuración familiar pendiente',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          padding: const EdgeInsets.all(8),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () {
            HapticFeedback.lightImpact();
            themeService.toggleTheme(context);
          },
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
            color: isDark ? const Color(0xFFFBBF24) : theme.colorScheme.onSurfaceVariant,
            size: 21,
          ),
          tooltip: 'Cambiar tema claro/oscuro',
        ),
        IconButton(
          padding: const EdgeInsets.all(8),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ActivityCenterScreen()),
            );
          },
          icon: Icon(
            Icons.notifications_none_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 22,
          ),
          tooltip: 'Actividad familiar',
        ),
        const SizedBox(width: 2),
        TouchableScale(
          onTap: () => _showProfileDialog(context),
          semanticLabel: 'Perfil y ajustes de cuenta',
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: GoogleFonts.plusJakartaSans(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _isMyTurnOnDate(DateTime date, Map<String, dynamic>? arrangement) {
    if (arrangement == null || arrangement['status'] != 'active') return true;
    final type = (arrangement['arrangement_type'] ?? arrangement['arrangementType']) as String? ?? 'alternating_weeks';
    final effectiveRaw = (arrangement['effective_from'] ?? arrangement['effectiveFrom']) as String?;
    final effective = effectiveRaw != null ? DateTime.tryParse(effectiveRaw) : null;
    final anchor = effective != null
        ? DateTime(effective.year, effective.month, effective.day)
        : DateTime(date.year, 1, 1);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = target.difference(anchor).inDays.abs();

    switch (type) {
      case 'alternating_weeks':
        return (diffDays ~/ 7) % 2 == 0;
      case 'two_two_three':
        const pattern = [true, true, false, false, true, true, true, false, false, true, true, false, false, false];
        return pattern[diffDays % 14];
      case 'weekdays_weekends':
        return date.weekday <= 5;
      default:
        return (diffDays ~/ 7) % 2 == 0;
    }
  }

  Widget _buildHeroCard(BuildContext context, double theyOwe, double iOwe) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final arrangement = _custodyData?['arrangement'] as Map<String, dynamic>?;
    final hasActiveCustody = arrangement != null && arrangement['status'] == 'active';
    final arrType = (arrangement?['arrangement_type'] ?? arrangement?['arrangementType']) as String? ?? '';
    final todayTurno = arrangement?['today_turno'] as Map<String, dynamic>?;
    final turnoName = todayTurno?['display_name'] as String?;
    final netBalance = theyOwe - iOwe;

    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final inspectedDate = now.add(Duration(days: _selectedWeekDayOffset));
    final isInspectedToday = _selectedWeekDayOffset == 0;
    final isMyTurnInspected = _isMyTurnOnDate(inspectedDate, arrangement);
    const weekLetters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    const shortMonths = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

    final sageColor = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
    final ochreColor = isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
    final activeTurnColor = isMyTurnInspected ? sageColor : ochreColor;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFF14181F).withValues(alpha: 0.05),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Franja Superior Interactiva: Custodia + Tira Semanal Táctil ──
          if (hasActiveCustody)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF162235)
                    : const Color(0xFFF2F5F9),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: 4,
                        height: 38,
                        decoration: BoxDecoration(
                          color: activeTurnColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.0, 0.14),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Column(
                            key: ValueKey<int>(_selectedWeekDayOffset),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isInspectedToday
                                    ? 'CUSTODIA HOY · ${_custodyTypeTitle(arrType).toUpperCase()}'
                                    : '${inspectedDate.day} ${shortMonths[inspectedDate.month - 1].toUpperCase()} · ${_custodyTypeTitle(arrType).toUpperCase()}',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  color: activeTurnColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isInspectedToday
                                    ? (turnoName != null ? 'Con $turnoName' : 'Turno activo contigo')
                                    : (isMyTurnInspected
                                        ? 'Turno contigo (${turnoName ?? "Titular"})'
                                        : 'Turno con co-padre/madre'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          HapticFeedback.lightImpact();
                          final result = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => const CustodySetupScreen(isChangeRequest: true),
                            ),
                          );
                          if (result == true) _loadData();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.primary,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 15),
                        label: Text(
                          'Acuerdo',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Tira semanal interactiva (toca cualquier día para previsualizar turno)
                  Row(
                    children: List.generate(7, (idx) {
                      final dayDate = monday.add(Duration(days: idx));
                      final offsetFromToday = dayDate
                          .difference(DateTime(now.year, now.month, now.day))
                          .inDays;
                      final isSelected = offsetFromToday == _selectedWeekDayOffset;
                      final isToday = offsetFromToday == 0;
                      final isMine = _isMyTurnOnDate(dayDate, arrangement);
                      final barColor = isMine ? sageColor : ochreColor;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedWeekDayOffset = offsetFromToday;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutBack,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : (isDark
                                      ? const Color(0xFF1F2E47)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : (isToday
                                        ? barColor.withValues(alpha: 0.7)
                                        : (isDark
                                            ? const Color(0xFF2B3B54)
                                            : const Color(0xFFE2E6EE))),
                                width: isToday && !isSelected ? 1.3 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  weekLetters[idx],
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? theme.colorScheme.onPrimary.withValues(alpha: 0.8)
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${dayDate.day}',
                                  style: AppTheme.monoFigures(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 16,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.onPrimary
                                        : barColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

          if (hasActiveCustody)
            Divider(height: 1, thickness: 1, color: theme.colorScheme.outline),

          // ── 2. Cuerpo Financiero Interactivo + Acciones Rápidas de 1 Toque ──
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _isBalanceMasked = !_isBalanceMasked;
                    });
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'BALANCE FAMILIAR',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _isBalanceMasked
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 13,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: _isBalanceMasked
                                ? Text(
                                    '\$ •••• MXN',
                                    key: const ValueKey('masked'),
                                    style: AppTheme.monoFigures(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  )
                                : TweenAnimationBuilder<double>(
                                    key: const ValueKey('unmasked'),
                                    tween: Tween<double>(begin: 0, end: netBalance),
                                    duration: const Duration(milliseconds: 550),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, val, _) {
                                      return Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            val == 0
                                                ? '\$0'
                                                : '${val > 0 ? "+" : "-"}\$${val.abs().toStringAsFixed(0)}',
                                            style: AppTheme.monoFigures(
                                              fontSize: 27,
                                              fontWeight: FontWeight.w700,
                                              color: val == 0
                                                  ? theme.colorScheme.onSurface
                                                  : (val > 0
                                                      ? theme.colorScheme.secondary
                                                      : theme.colorScheme.tertiary),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'MXN',
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: (theyOwe == 0 && iOwe == 0)
                              ? theme.colorScheme.secondaryContainer
                              : theme.colorScheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              (theyOwe == 0 && iOwe == 0)
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              size: 14,
                              color: (theyOwe == 0 && iOwe == 0)
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              (theyOwe == 0 && iOwe == 0)
                                  ? 'Cuentas al día'
                                  : 'Por conciliar',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: (theyOwe == 0 && iOwe == 0)
                                    ? theme.colorScheme.onSecondaryContainer
                                    : theme.colorScheme.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0E141F)
                        : const Color(0xFFF8F7F3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildHeroMetric(
                          'A tu favor',
                          _isBalanceMasked ? '\$ ••••' : '\$${theyOwe.toStringAsFixed(2)}',
                          theme.colorScheme.secondary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: theme.colorScheme.outline,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildHeroMetric(
                          'Por liquidar',
                          _isBalanceMasked ? '\$ ••••' : '\$${iOwe.toStringAsFixed(2)}',
                          iOwe > 0
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Barra de Acciones Rápidas Táctiles (Action & Reaction)
                Row(
                  children: [
                    Expanded(
                      child: _buildHeroQuickActionPill(
                        context,
                        icon: Icons.add_card_rounded,
                        label: '+ Gasto',
                        accentColor: sageColor,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (!MainScreen.switchTab(context, 2)) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildHeroQuickActionPill(
                        context,
                        icon: Icons.event_available_rounded,
                        label: '+ Evento',
                        accentColor: theme.colorScheme.primary,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (!MainScreen.switchTab(context, 1)) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const CalendarScreen()),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildHeroQuickActionPill(
                        context,
                        icon: Icons.auto_awesome_rounded,
                        label: 'Mediador IA',
                        accentColor: ochreColor,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (!MainScreen.switchTab(context, 5)) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AiChatScreen()),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (_hasFamily && iOwe > 0) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: Text(
                        'Liquidar saldo pendiente (\$${iOwe.toStringAsFixed(2)})',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () {
                        if (!MainScreen.switchTab(context, 2)) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                          );
                        }
                      },
                    ),
                  ),
                ],
                if (!_hasFamily) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_home_outlined, size: 19),
                      label: Text(
                        'Configurar familia ahora',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const FamilySetupScreen(isDismissible: true),
                          ),
                        );
                        _loadData();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroQuickActionPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return TouchableScale(
      onTap: onTap,
      scaleDown: 0.94,
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark
              ? accentColor.withValues(alpha: 0.12)
              : accentColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.35 : 0.25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: accentColor),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? theme.colorScheme.onSurface : accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroMetric(String label, String value, Color accent) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTheme.monoFigures(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
      ],
    );
  }

  Future<void> _promptAddChild() async {
    final name = await showTextInputDialog(
      context: context,
      title: 'Agregar hijo/a',
      labelText: 'Nombre del hijo/a (ej. Mateo)',
      textCapitalization: TextCapitalization.words,
    );

    if (name == null || name.isEmpty || !mounted) return;

    final id = await familyService.createChild(name);
    if (!mounted) return;
    if (id != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hijo/a registrado exitosamente')),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al registrar hijo/a')),
      );
    }
  }

  String _formatChildSubtitle(Map<String, dynamic> child) {
    final birthDateRaw = child['birthDate'] ?? child['birth_date'];
    if (birthDateRaw == null || birthDateRaw.toString().isEmpty) {
      return 'Ver expediente →';
    }
    try {
      final birthDate = DateTime.parse(birthDateRaw.toString());
      final now = DateTime.now();
      int years = now.year - birthDate.year;
      if (now.month < birthDate.month ||
          (now.month == birthDate.month && now.day < birthDate.day)) {
        years--;
      }
      if (years <= 0) {
        final months =
            (now.year - birthDate.year) * 12 + now.month - birthDate.month;
        return months <= 1 ? '1 mes' : '$months meses';
      }
      return '$years años';
    } catch (_) {
      return 'Perfil activo';
    }
  }

  Widget _buildChildrenRow() {
    if (!_hasFamily) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final safeSelectedIdx = _children.isEmpty
        ? 0
        : _selectedChildIndex.clamp(0, _children.length - 1);
    final selectedChild = _children.isNotEmpty ? _children[safeSelectedIdx] : null;
    final selectedChildName =
        selectedChild?['displayName'] as String? ?? 'Hijo/a';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: (76 * textScale).clamp(76.0, 112.0),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _children.isEmpty ? 1 : _children.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              if (_children.isEmpty) {
                return _buildChildPill(
                  label: 'Sin perfiles',
                  subtitle: 'Toca para añadir',
                  accent: const Color(0xFFE7EDF7),
                  icon: Icons.add,
                  onTap: _promptAddChild,
                );
              }

              if (index == _children.length) {
                return _buildChildPill(
                  label: 'Agregar',
                  subtitle: 'Nuevo perfil',
                  accent: const Color(0xFFEAF0FF),
                  icon: Icons.add,
                  onTap: _promptAddChild,
                );
              }

              final child = _children[index];
              final name = child['displayName'] as String? ?? 'Hijo/a';
              final subtitle = _formatChildSubtitle(child);
              final isSelected = index == safeSelectedIdx;
              final accentColors = [
                const Color(0xFFE7F0FF),
                const Color(0xFFFFEEF0),
                const Color(0xFFEAF7F0),
                const Color(0xFFFFF6E6),
              ];

              return _buildChildPill(
                label: name,
                subtitle: subtitle,
                accent: accentColors[index % accentColors.length],
                isSelected: isSelected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (_selectedChildIndex == index) {
                    _showChildDetailsSheet(child);
                  } else {
                    setState(() {
                      _selectedChildIndex = index;
                    });
                  }
                },
              );
            },
          ),
        ),
        if (selectedChild != null) ...[
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: Container(
              key: ValueKey<String>('child_strip_$selectedChildName'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF141E2E)
                    : const Color(0xFFEEECE5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outline,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Atajos de $selectedChildName:',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  _buildChildMiniChip(
                    icon: Icons.medical_services_outlined,
                    label: 'Salud',
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (!MainScreen.switchTab(context, 4)) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MedicalRecordScreen()),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  _buildChildMiniChip(
                    icon: Icons.receipt_long_outlined,
                    label: 'Gasto',
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (!MainScreen.switchTab(context, 2)) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  _buildChildMiniChip(
                    icon: Icons.open_in_new_rounded,
                    label: 'Ficha',
                    onTap: () => _showChildDetailsSheet(selectedChild),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildChildMiniChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return TouchableScale(
      onTap: onTap,
      scaleDown: 0.93,
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: theme.colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChildDetailsSheet(Map<String, dynamic> child) {
    HapticFeedback.lightImpact();
    final name = child['displayName'] as String? ?? 'Hijo/a';
    final birthDate = child['birthDate'] as String? ?? 'No registrada';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final sheetTheme = Theme.of(ctx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSheetDark ? const Color(0xFF475569) : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: isSheetDark
                          ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                          : const Color(0xFFE7F0FF),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'H',
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF0E5CC9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: sheetTheme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Fecha de nacimiento: $birthDate',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: isSheetDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF064E3B).withValues(alpha: 0.5)
                        : const Color(0xFFEAF7F0),
                    child: Icon(
                      Icons.receipt_long_rounded,
                      color: isSheetDark ? const Color(0xFF34D399) : const Color(0xFF027A48),
                    ),
                  ),
                  title: const Text(
                    'Registrar gasto asociado',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Crear gasto para $name'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!MainScreen.switchTab(context, 2)) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                      );
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF78350F).withValues(alpha: 0.45)
                        : const Color(0xFFFFF6E6),
                    child: Icon(
                      Icons.medical_services_rounded,
                      color: isSheetDark ? const Color(0xFFFBBF24) : const Color(0xFFB54708),
                    ),
                  ),
                  title: const Text(
                    'Ficha Médica',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Alergias, vacunas y seguro de $name'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!MainScreen.switchTab(context, 4)) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MedicalRecordScreen(),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                        : const Color(0xFFE7EDF7),
                    child: Icon(
                      Icons.event_rounded,
                      color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF0E5CC9),
                    ),
                  ),
                  title: const Text(
                    'Agenda y traslados',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Ver eventos de $name en el calendario'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!MainScreen.switchTab(context, 1)) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CalendarScreen()),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChildPill({
    required String label,
    required String subtitle,
    required Color accent,
    IconData? icon,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'H';

    return TouchableScale(
      onTap: onTap ?? () {},
      scaleDown: 0.96,
      semanticLabel: '$label, $subtitle',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 170,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF1A273D) : const Color(0xFFFDFCFA))
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: icon != null
                    ? theme.colorScheme.surfaceContainerHighest
                    : (isSelected
                        ? theme.colorScheme.primary
                        : (isDark
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.primary.withValues(alpha: 0.1))),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: icon != null
                  ? Icon(
                      icon,
                      color: theme.colorScheme.primary,
                      size: 18,
                    )
                  : Text(
                      initial,
                      style: AppTheme.displaySerif(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.primary,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 5),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isSelected ? 'Expediente activo' : subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTheme.displaySerif(
            fontSize: 21,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return GridView.count(
      padding: EdgeInsets.zero,
      crossAxisCount: 2,
      childAspectRatio: (1.38 / textScale).clamp(0.92, 1.38),
      shrinkWrap: true,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildActionCard(
          icon: Icons.receipt_long_rounded,
          title: 'Gastos',
          subtitle: 'Registra comprobantes y balance.',
          accent: const Color(0xFFFFF0E7),
          iconColor: const Color(0xFFF27A32),
          onTap: () {
            if (!MainScreen.switchTab(context, 2)) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpensesScreen()),
              );
            }
          },
        ),
        _buildActionCard(
          icon: Icons.calendar_month_rounded,
          title: 'Calendario',
          subtitle: 'Coordina traslados, citas y actividades.',
          accent: const Color(0xFFEAF0FF),
          iconColor: const Color(0xFF315FD6),
          onTap: () {
            if (!MainScreen.switchTab(context, 1)) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CalendarScreen()),
              );
            }
          },
        ),
        _buildActionCard(
          icon: Icons.school_rounded,
          title: 'Escuela',
          subtitle: 'Circulares, notas y pagos escolares.',
          accent: const Color(0xFFE0F2FE),
          iconColor: const Color(0xFF0369A1),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SchoolScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.chat_bubble_rounded,
          title: 'Mensajes',
          subtitle: 'Revisa acuerdos y conversaciones recientes.',
          accent: const Color(0xFFEAF8F5),
          iconColor: const Color(0xFF1B9B7B),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MessagesScreen()),
            );
          },
        ),
        if (aiFeatureEnabled)
          _buildActionCard(
            icon: Icons.smart_toy_rounded,
            title: 'Asistente de redacción',
            subtitle: 'Prepara propuestas de comunicación neutral.',
            accent: const Color(0xFFF3EEFF),
            iconColor: const Color(0xFF7653D6),
            onTap: () {
              if (!_hasFamily) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Crea o únete a una familia antes de usar el asistente.',
                    ),
                  ),
                );
                return;
              }
              if (!MainScreen.switchTab(context, 5)) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AiChatScreen()),
                );
              }
            },
          )
        else
          _buildActionCard(
            icon: Icons.auto_stories_rounded,
            title: 'Diario familiar',
            subtitle: 'Hitos, recuerdos y momentos especiales.',
            accent: const Color(0xFFF3EEFF),
            iconColor: const Color(0xFF7653D6),
            onTap: () {
              if (!MainScreen.switchTab(context, 3)) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DiaryScreen()),
                );
              }
            },
          ),
        _buildActionCard(
          icon: Icons.folder_open_rounded,
          title: 'Baúl familiar',
          subtitle: 'Documentos, archivos y respaldo compartido.',
          accent: const Color(0xFFEEF1FE),
          iconColor: const Color(0xFF4A5FD4),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const VaultScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.settings_suggest_rounded,
          title: 'Familia',
          subtitle: 'Invitaciones, roles y configuración.',
          accent: const Color(0xFFF6F7FA),
          iconColor: const Color(0xFF5D6B7C),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    String badgeText = 'ACTIVO';
    if (title == 'Gastos') badgeText = '50 / 50';
    if (title == 'Calendario') badgeText = 'TURNOS';
    if (title == 'Escuela') badgeText = 'BOLETAS';
    if (title == 'Mensajes') badgeText = 'BITÁCORA';
    if (title.contains('Asistente')) badgeText = 'IA BIFF';
    if (title.contains('Baúl')) badgeText = 'SHA-256';

    return TouchableScale(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      scaleDown: 0.96,
      semanticLabel: '$title. $subtitle',
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outline,
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 12,
                bottom: 12,
                child: Container(
                  width: 3.5,
                  decoration: BoxDecoration(
                    color: iconColor,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(3),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 13, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: isDark ? 0.16 : 0.10),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(icon, color: iconColor, size: 18),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1B2536)
                                : const Color(0xFFF1EFE9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                badgeText,
                                style: AppTheme.monoFigures(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.north_east_rounded,
                                size: 11,
                                color: iconColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        height: 1.28,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoFamilyCard() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          );
          _loadData();
        },
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardTheme.color ?? theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF2D3D5D).withValues(alpha: 0.6)
                  : const Color(0xFFE3E9F3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFEF7B2D).withValues(alpha: 0.2)
                      : const Color(0xFFFFF2E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFFEF7B2D),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aún no tienes una familia',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toca aquí para crear una o unirte con un código.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF667085),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? const Color(0xFF64748B)
                    : const Color(0xFF98A2B3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyEventCard() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2D3D5D).withValues(alpha: 0.6)
              : const Color(0xFFE3E9F3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF315FD6).withValues(alpha: 0.2)
                  : const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.event_available_rounded,
              color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF315FD6),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sin eventos próximos',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tu agenda está despejada. Puedes crear un evento nuevo desde aquí.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF667085),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextEventCard(Map<String, dynamic> event) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final title = event['title'] as String? ?? 'Evento';
    final dateStr = event['eventDate'] ?? event['date'] ?? '';
    final time = event['eventTime'] ?? event['time'] ?? '';
    final location = event['location'] as String? ?? '';

    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final now = DateTime.now();
      final isToday =
          d.year == now.year && d.month == now.month && d.day == now.day;
      final isTomorrow =
          d.difference(DateTime(now.year, now.month, now.day)).inDays == 1;
      formattedDate = isToday
          ? 'Hoy'
          : isTomorrow
          ? 'Mañana'
          : '${d.day}/${d.month}/${d.year}';
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2D3D5D).withValues(alpha: 0.6)
              : const Color(0xFFE3E9F3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF315FD6).withValues(alpha: 0.2)
                      : const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.event_rounded,
                  color: isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF315FD6),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$formattedDate${time.toString().isNotEmpty ? ' • $time' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF667085),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF667085),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF667085),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightRow(double theyOwe, double iOwe) {
    return Row(
      children: [
        Expanded(
          child: _buildInsightCard(
            title: 'Balance',
            value: theyOwe >= iOwe ? 'A favor' : 'Pendiente',
            subtitle: 'Resumen de gastos compartidos',
            accent: const Color(0xFFEAF7F0),
            icon: Icons.account_balance_wallet_outlined,
            iconColor: const Color(0xFF1B9B7B),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildInsightCard(
            title: 'Hijos',
            value: _children.isEmpty
                ? 'Sin perfiles'
                : '${_children.length} activos',
            subtitle: 'Perfiles disponibles en familia',
            accent: const Color(0xFFFFF4EA),
            icon: Icons.favorite_border_rounded,
            iconColor: const Color(0xFFEF7B2D),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard({
    required String title,
    required String value,
    required String subtitle,
    required Color accent,
    required IconData icon,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2D3D5D).withValues(alpha: 0.6)
              : const Color(0xFFE3E9F3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? accent.withValues(alpha: 0.2) : accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.35,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
            ),
          ),
        ],
      ),
    );
  }
}

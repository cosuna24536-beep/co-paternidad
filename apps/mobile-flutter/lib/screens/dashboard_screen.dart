import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';
import 'calendar_screen.dart';
import 'diary_screen.dart';
import 'expenses_screen.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';
import 'medical_record_screen.dart';
import 'school_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';
import 'vault_screen.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/custody_banner.dart';
import '../widgets/custody_swap_card.dart';
import '../widgets/custody_checkin_card.dart';
import '../widgets/request_swap_dialog.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/touchable_scale.dart';
import '../widgets/tactile_3d_button.dart';
import '../services/theme_service.dart';
import '../models/subscription.dart';
import '../theme/app_theme.dart';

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
  List<Map<String, dynamic>> _tasks = [];
  bool _checkinEnabled = false;
  bool _hasFamily = false;
  bool _isLoading = true;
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
        familyService.fetchTasks(),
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
        _tasks = results[6] as List<Map<String, dynamic>>? ?? [];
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
        _tasks = [];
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
        familyService.fetchTasks(),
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
        _tasks = results[6] as List<Map<String, dynamic>>? ?? [];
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
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.1),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                      ? Image.network(
                          user.photoUrl!,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              user.displayName.isNotEmpty == true
                                  ? user.displayName[0].toUpperCase()
                                  : 'U',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        )
                      : Center(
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
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user?.displayName ?? 'Usuario',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 8),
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
                      vertical: 8,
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
                        const SizedBox(width: 8),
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
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.wb_sunny_outlined, size: 16),
                    label: Text('Claro', style: TextStyle(fontSize: 12)),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.nightlight_round, size: 16),
                    label: Text('Oscuro', style: TextStyle(fontSize: 12)),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto, size: 16),
                    label: Text('Auto', style: TextStyle(fontSize: 12)),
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
                    16,
                    16,
                    16,
                    bottomInset > 0 ? bottomInset + 120 : 120,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(context, initial),
                      const SizedBox(height: 12),
                      _buildHeroCard(context, theyOwe, iOwe),
                      if (_hasFamily) ...[
                        if (_custodySwaps.any(
                          (s) =>
                              s['status'] == 'pending' ||
                              s['status'] == 'counter_proposed',
                        )) ...[
                          const SizedBox(height: 12),
                          ..._custodySwaps
                              .where(
                                (s) =>
                                    s['status'] == 'pending' ||
                                    s['status'] == 'counter_proposed',
                              )
                              .map(
                                (swap) => CustodySwapCard(
                                  swap: swap as Map<String, dynamic>,
                                  currentUserId: familyService.currentUserId,
                                  onActionCompleted: _loadData,
                                ),
                              ),
                        ],
                        CustodyBanner(
                          arrangement:
                              _custodyData?['arrangement']
                                  as Map<String, dynamic>?,
                          onRefresh: _loadData,
                        ),
                        if (_checkinEnabled) ...[
                          const SizedBox(height: 12),
                          CustodyCheckinCard(
                            currentUserId: familyService.currentUserId,
                            onCheckinUpdated: _loadData,
                          ),
                        ],
                        const SizedBox(height: 12),
                        _buildNowAndNextSection(context),
                      ],
                      const SizedBox(height: 16),
                      _buildSectionHeader(
                        'Próximo evento',
                        'Lo que sigue para tu familia',
                      ),
                      const SizedBox(height: 12),
                      if (_isLoading)
                        const ShimmerListCard()
                      else if (!_hasFamily)
                        _buildNoFamilyCard()
                      else if (_nextEvents.isEmpty)
                        _buildEmptyEventCard()
                      else
                        _buildNextEventCard(_nextEvents.first),
                      const SizedBox(height: 24),
                      _buildToolsInlineHeader(),
                      const SizedBox(height: 12),
                      _buildActionGrid(context),
                      const SizedBox(height: 24),
                      _buildChildrenRow(),
                      const SizedBox(height: 24),
                      _buildSectionHeader(
                        'Estado del hogar',
                        'Señales rápidas para operar sin fricción',
                      ),
                      const SizedBox(height: 12),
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

  Widget _buildTopBar(BuildContext context, String initial) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Image.asset(
            'assets/images/logo.png',
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CoParenting MX',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _hasFamily
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _hasFamily
                          ? 'Familia sincronizada'
                          : 'Sin familia configurada',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _hasFamily
                            ? (isDark
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF059669))
                            : (isDark
                                  ? const Color(0xFFFBBF24)
                                  : const Color(0xFFD97706)),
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
                      if (!isPlus && !isTrial) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF7C3AED).withValues(alpha: 0.3)
                              : const Color(0xFFF3E8FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isTrial ? 'Trial Plus' : sub.planDisplayName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? const Color(0xFFA78BFA)
                                : const Color(0xFF7C3AED),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          padding: const EdgeInsets.all(AppSpacing.s8),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () {
            HapticFeedback.lightImpact();
            themeService.toggleTheme(context);
          },
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
            color: isDark ? Colors.amber : const Color(0xFF5A6678),
            size: 20,
          ),
          tooltip: 'Cambiar tema claro/oscuro',
        ),
        const SizedBox(width: 4),
        TouchableScale(
          onTap: () => _showProfileDialog(context),
          semanticLabel: 'Perfil y ajustes de cuenta',
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF2B303A)
                      : const Color(0xFFE5E7EB),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child:
                    (authService.currentUser?.photoUrl != null &&
                        authService.currentUser!.photoUrl!.isNotEmpty)
                    ? Image.network(
                        authService.currentUser!.photoUrl!,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Text(
                            initial,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initial,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(BuildContext context, double theyOwe, double iOwe) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final arr = _custodyData?['arrangement'] as Map<String, dynamic>?;
    final pctA =
        (arr?['expenseSplitPctA'] ?? arr?['expense_split_pct_a'] as num?)
            ?.toInt() ??
        50;
    final pctB = 100 - pctA;
    final childNames = _children
        .map((c) => (c['displayName'] ?? c['name'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final childrenSummary = !_hasFamily
        ? 'Aún falta crear o unirse a una familia'
        : _children.isEmpty
        ? 'Sin hijos registrados aún'
        : _children.length == 1
        ? '1 hijo registrado${childNames.isNotEmpty ? ' · ${childNames.first}' : ''}'
        : '${_children.length} hijos registrados${childNames.isNotEmpty ? ' · ${childNames.join(' y ')}' : ''}';

    final netBalance = theyOwe - iOwe;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _hasFamily
                          ? 'Familia conectada'
                          : 'Configuración pendiente',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppTheme.onSurfaceDark
                            : AppTheme.onSurfaceLight,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      childrenSummary,
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (_hasFamily)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                    vertical: AppSpacing.s4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.surfaceElevatedDark
                        : const Color(0xFFF1F5F9),
                    borderRadius: AppRadius.br12,
                    border: Border.all(
                      color: isDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  child: Text(
                    '$pctA% / $pctB%',
                    style: AppTypography.mono(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppTheme.onSurfaceDark
                          : AppTheme.onSurfaceLight,
                    ),
                  ),
                ),
            ],
          ),
          if (_hasFamily) ...[
            AppSpacing.v12,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  netBalance.abs() < 0.01
                      ? 'Balance al día'
                      : (netBalance >= 0 ? 'Saldo a favor' : 'Saldo por pagar'),
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '\$${netBalance.abs().toStringAsFixed(0)}',
                      textAlign: TextAlign.right,
                      style: AppTypography.mono(
                        fontSize: AppTypography.display44,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: netBalance.abs() < 0.01
                            ? (isDark
                                  ? AppTheme.onSurfaceDark
                                  : AppTheme.onSurfaceLight)
                            : (netBalance >= 0
                                  ? (isDark
                                        ? AppTheme.secondaryDark
                                        : AppTheme.secondaryLight)
                                  : (isDark
                                        ? AppTheme.tertiaryDark
                                        : AppTheme.tertiaryLight)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          AppSpacing.v12,
          Row(
            children: [
              Expanded(
                child: _buildHeroMetric(
                  'Te deben',
                  '\$${theyOwe.toStringAsFixed(0)}',
                  theyOwe > 0
                      ? (isDark
                            ? const Color(0xFF34D399)
                            : const Color(0xFF059669))
                      : (isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildHeroMetric(
                  'Debes',
                  '\$${iOwe.toStringAsFixed(0)}',
                  iOwe > 0
                      ? (isDark
                            ? const Color(0xFFFB923C)
                            : const Color(0xFFEA580C))
                      : (isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildHeroMetric(
                  'Estado',
                  !_hasFamily
                      ? 'Sin familia'
                      : (iOwe == 0 ? 'Al día' : 'Pendiente'),
                  isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          if (_hasFamily && iOwe > 0) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC097),
                  foregroundColor: const Color(0xFF7C2D12),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: Text(
                  'Saldar deuda pendiente (\$${iOwe.toStringAsFixed(2)})',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0E5CC9),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.add_home_outlined, size: 20),
                label: Text(
                  'Configurar familia ahora',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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
    );
  }

  Widget _buildHeroMetric(String label, String value, Color accent) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isNumeric = value.startsWith('\$');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceElevatedDark : const Color(0xFFF8FAFC),
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              fontWeight: FontWeight.w400,
              color: isDark
                  ? AppTheme.onSurfaceVariantDark
                  : AppTheme.onSurfaceVariantLight,
            ),
          ),
          AppSpacing.v4,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(
              value,
              textAlign: isNumeric ? TextAlign.right : TextAlign.left,
              style: isNumeric
                  ? AppTypography.mono(
                      fontSize: AppTypography.body16,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    )
                  : AppTypography.sans(
                      fontSize: AppTypography.body16,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
            ),
          ),
        ],
      ),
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
      return 'Edad sin registrar';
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

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return SizedBox(
      height: (78 * textScale).clamp(78.0, 116.0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _children.isEmpty ? 1 : _children.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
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
            onTap: () => _showChildDetailsSheet(child),
          );
        },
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? const Color(0xFF475569)
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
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
                          color: isSheetDark
                              ? const Color(0xFF60A5FA)
                              : const Color(0xFF0E5CC9),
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
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: sheetTheme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Fecha de nacimiento: $birthDate',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: isSheetDark
                                  ? const Color(0xFF94A3B8)
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF064E3B).withValues(alpha: 0.5)
                        : const Color(0xFFEAF7F0),
                    child: Icon(
                      Icons.receipt_long_rounded,
                      color: isSheetDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF027A48),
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
                        MaterialPageRoute(
                          builder: (_) => const ExpensesScreen(),
                        ),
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
                      color: isSheetDark
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFB54708),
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
                    // Salud ya no es pestaña del dock: abrir siempre como pantalla propia
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MedicalRecordScreen(),
                      ),
                    );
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
                      color: isSheetDark
                          ? const Color(0xFF60A5FA)
                          : const Color(0xFF0E5CC9),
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
                        MaterialPageRoute(
                          builder: (_) => const CalendarScreen(),
                        ),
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
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'H';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 165,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: AppRadius.br24,
          border: Border.all(
            color: isDark
                ? AppTheme.outlineDark
                : AppTheme.outlineLight,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? accent.withValues(alpha: 0.25) : accent,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: icon != null
                  ? Icon(
                      icon,
                      color: isDark
                          ? const Color(0xFF4D8EFF)
                          : const Color(0xFF0E5CC9),
                      size: 20,
                    )
                  : Text(
                      initial,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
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
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
          ),
        ),
      ],
    );
  }

  Widget _buildNowAndNextSection(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    const dayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const monthNames = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    final todayLabel =
        '${dayNames[now.weekday - 1]} ${now.day} ${monthNames[now.month - 1]}';

    // Filtrar eventos de hoy
    final todayEvents = _nextEvents.where((e) {
      final dateStr = (e['eventDate'] ?? e['date'] ?? '').toString();
      if (dateStr.isEmpty) return false;
      try {
        final d = DateTime.parse(dateStr);
        return d.year == now.year && d.month == now.month && d.day == now.day;
      } catch (_) {
        return false;
      }
    }).toList();

    // Filtrar tareas pendientes relevantes (hoy o prioridad alta)
    final todayTasks = _tasks.where((t) {
      if (t['status'] == 'completed') return false;
      final dueDate = t['due_date']?.toString();
      if (dueDate != null && dueDate.isNotEmpty) {
        try {
          final d = DateTime.parse(dueDate);
          if (d.year == now.year && d.month == now.month && d.day == now.day) {
            return true;
          }
        } catch (_) {}
      }
      return t['priority'] == 'high';
    }).toList();

    final hasItems = todayEvents.isNotEmpty || todayTasks.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado editorial de la sección
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF3B82F6),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Logística de Hoy',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFF1F5F9)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF242830)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF2E3440)
                        : const Color(0xFFE2E8F0),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  todayLabel,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF475569),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Carrusel horizontal o empty state sereno
          if (!hasItems)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF181A1F)
                    : const Color(0xFFF8FAFC),
                borderRadius: AppRadius.br16,
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF242830)
                      : const Color(0xFFE2E8F0),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF065F46).withValues(alpha: 0.3)
                          : const Color(0xFFEAF7F0),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(
                      Icons.spa_outlined,
                      size: 17,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Día despejado de pendientes',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sin citas médicas ni tareas programadas para hoy.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 98,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  ...todayEvents.map((ev) {
                    final title = ev['title'] as String? ?? 'Evento';
                    final time = ev['eventTime'] ?? ev['time'] ?? 'Hoy';
                    final loc = ev['location'] as String? ?? '';
                    return Container(
                      width: 215,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B).withValues(alpha: 0.7)
                            : const Color(0xFFF1F5F9),
                        borderRadius: AppRadius.br16,
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF2563EB,
                                  ).withValues(alpha: 0.2),
                                  borderRadius: AppRadius.br12,
                                ),
                                child: Text(
                                  time.toString(),
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF60A5FA),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: Color(0xFF60A5FA),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (loc.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              loc,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  ...todayTasks.map((t) {
                    final title = t['title'] as String? ?? 'Tarea';
                    final isHigh = t['priority'] == 'high';
                    return Container(
                      width: 215,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B).withValues(alpha: 0.7)
                            : const Color(0xFFF1F5F9),
                        borderRadius: AppRadius.br16,
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isHigh
                                      ? const Color(
                                          0xFFEF4444,
                                        ).withValues(alpha: 0.18)
                                      : const Color(
                                          0xFF0284C7,
                                        ).withValues(alpha: 0.18),
                                  borderRadius: AppRadius.br12,
                                ),
                                child: Text(
                                  isHigh ? 'Urgente' : 'Pendiente',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isHigh
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFF38BDF8),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.task_alt_rounded,
                                size: 15,
                                color: Color(0xFF38BDF8),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tarea familiar',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // Banda de 3 accesos rápidos contextuales
          _buildQuickActionsStrip(context),
        ],
      ),
    );
  }

  Widget _buildQuickActionsStrip(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget buildPill({
      required IconData icon,
      required String label,
      required Color iconColor,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: Tactile3DButton(
          onTap: onTap,
          borderRadius: 12,
          depth: 2.2,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          constraints: const BoxConstraints(minHeight: 48),
          backgroundColor: isDark ? const Color(0xFF22262E) : Colors.white,
          borderColor: isDark
              ? const Color(0xFF333B48)
              : const Color(0xFFE2E8F0),
          highlightColor: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.95),
          shadowColor: isDark
              ? const Color(0xFF111317)
              : const Color(0xFFCBD5E1),
          semanticLabel: label,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: iconColor),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFFF1F5F9)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        buildPill(
          icon: Icons.add_card_rounded,
          label: 'Gasto',
          iconColor: const Color(0xFFF97316),
          onTap: () {
            if (!MainScreen.switchTab(context, 2)) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpensesScreen()),
              );
            }
          },
        ),
        const SizedBox(width: 8),
        buildPill(
          icon: Icons.add_task_rounded,
          label: 'Tarea',
          iconColor: const Color(0xFF0284C7),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasksScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        buildPill(
          icon: Icons.swap_horiz_rounded,
          label: 'Turno',
          iconColor: const Color(0xFFEAB308),
          onTap: () {
            showDialog<bool>(
              context: context,
              builder: (ctx) => RequestSwapDialog(initialDate: DateTime.now()),
            ).then((val) {
              if (val == true) _loadData();
            });
          },
        ),
      ],
    );
  }

  Widget _buildToolsInlineHeader() {
    final theme = Theme.of(context);

    return Text(
      'Módulos de Apoyo Familiar',
      style: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return GridView.count(
      padding: EdgeInsets.zero,
      crossAxisCount: 2,
      childAspectRatio: (1.8 / textScale).clamp(1.1, 1.8),
      shrinkWrap: true,
      crossAxisSpacing: AppSpacing.s12,
      mainAxisSpacing: AppSpacing.s12,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildActionCard(
          icon: Icons.medical_services_rounded,
          title: 'Salud Infantil',
          subtitle: 'Curvas OMS, vacunas y recetas.',
          accent: const Color(0xFFFEE2E2),
          iconColor: const Color(0xFFDC2626),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MedicalRecordScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.school_rounded,
          title: 'Escuela',
          subtitle: 'Circulares, eventos y tareas.',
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
          icon: Icons.folder_open_rounded,
          title: 'Bóveda Legal',
          subtitle: 'CURP, actas y pólizas médicas.',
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
          icon: Icons.auto_stories_rounded,
          title: 'Diario Familiar',
          subtitle: 'Hitos, fotos y recuerdos.',
          accent: const Color(0xFFF3EEFF),
          iconColor: const Color(0xFF7653D6),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DiaryScreen()),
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

    return Tactile3DButton(
      onTap: onTap,
      borderRadius: 16,
      depth: 2.6,
      padding: const EdgeInsets.all(12),
      backgroundColor: isDark ? const Color(0xFF1E2127) : Colors.white,
      borderColor: isDark ? const Color(0xFF2C323E) : const Color(0xFFE2E8F0),
      highlightColor: isDark
          ? Colors.white.withValues(alpha: 0.07)
          : Colors.white.withValues(alpha: 0.95),
      shadowColor: isDark ? const Color(0xFF101216) : const Color(0xFFCBD5E1),
      semanticLabel: '$title. $subtitle',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF262B34)
                      : const Color(0xFFF1F5F9),
                  borderRadius: AppRadius.br12,
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF333B48)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Icon(
                  icon,
                  color: isDark
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFF334155),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? const Color(0xFFF1F5F9)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.35,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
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
          padding: const EdgeInsets.all(16),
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
              const SizedBox(width: 12),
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
                        fontSize: 14,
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
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: AppRadius.br16,
                ),
                child: Icon(
                  Icons.event_available_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              AppSpacing.h12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sin eventos próximos',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      'Tu agenda está despejada. Crea el primer evento en tu calendario.',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        height: 1.4,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.v16,
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.08,
                ),
                side: BorderSide(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
                minimumSize: const Size(44, 48),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              ),
              icon: const Icon(Icons.calendar_today_outlined, size: 20),
              label: Text(
                'Ir al Calendario',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
              onPressed: () {
                if (!MainScreen.switchTab(context, 1)) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CalendarScreen()),
                  );
                }
              },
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
      padding: const EdgeInsets.all(24),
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
                  borderRadius: AppRadius.br16,
                ),
                child: Icon(
                  Icons.event_rounded,
                  color: isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF315FD6),
                ),
              ),
              const SizedBox(width: 12),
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
                        fontSize: 14,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF7F9FC),
                borderRadius: AppRadius.br16,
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
                        fontSize: 14,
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
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: AppRadius.br24,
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
              borderRadius: AppRadius.br16,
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
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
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

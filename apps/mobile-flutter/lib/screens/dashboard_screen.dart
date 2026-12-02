import '../widgets/hero_transitions.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../utils/money.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense_logic.dart';
import '../models/home_summary.dart';
import '../models/custody_calendar.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import 'diary_screen.dart';
import 'main_screen.dart';
import '../widgets/home_sections.dart';
import '../app_features.dart';
import 'legal_documents_screen.dart';
import 'custody_history_screen.dart';
import 'p2p_chat_screen.dart';
import 'medical_record_screen.dart';
import 'profile_screen.dart';
import 'school_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';
import 'vault_screen.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/child_filter_bar.dart';
import '../widgets/custody_banner.dart';
import '../widgets/expense_receipt_actions.dart';
import '../widgets/family_alert_card.dart';
import '../widgets/home_cards.dart';
import '../widgets/custody_swap_card.dart';
import '../widgets/custody_checkin_card.dart';
import '../widgets/request_swap_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/touchable_scale.dart';
import '../widgets/tactile_3d_button.dart';
import '../services/theme_service.dart';
import '../models/subscription.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/first_steps_card.dart';
import 'custody_setup_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _nextEvents = [];
  List<dynamic> get _activeEvents => _nextEvents.where((e) {
    if (e is! Map || isEventCancelled(e)) return false;
    if (_selectedChildId == null) return true;
    final cid = (e['childId'] ?? e['child_id'])?.toString();
    return cid == null || cid.isEmpty || cid == _selectedChildId;
  }).toList();
  List<Map<String, dynamic>> _children = [];
  String? _selectedChildId;
  Map<String, dynamic>? _balance;
  Map<String, dynamic>? _custodyData;
  List<dynamic> _custodySwaps = [];
  List<dynamic> _expenses = [];
  List<Map<String, dynamic>> _members = [];
  ({int count, String? senderName})? _unread;
  List<Map<String, dynamic>> _tasks = [];
  bool _checkinEnabled = false;
  bool _hasFamily = false;
  bool _isLoading = true;
  bool _loadError = false;
  Subscription? _subscription;
  Timer? _autoRefreshTimer;
  StreamSubscription<void>? _chatPushSub;
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<double> _compact = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final v = (_scroll.offset / 60).clamp(0.0, 1.0);
      if (v != _compact.value) _compact.value = v;
    });
    _loadData();
    _chatPushSub = NotificationService().chatPushes.stream.listen((_) => _refreshUnread());
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _silentReloadData();
    });
  }

  /// Misma señal que la insignia de la nav: refresca solo la métrica de mensajes.
  Future<void> _refreshUnread() async {
    try {
      final u = await familyService.fetchChatUnread();
      if (mounted) setState(() => _unread = u);
    } catch (_) {}
  }

  @override
  void dispose() {
    _chatPushSub?.cancel();
    _autoRefreshTimer?.cancel();
    _scroll.dispose();
    _compact.dispose();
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
        familyService.fetchExpenses(),
        familyService.fetchMembers(),
        familyService.fetchChatUnread(),
        familyService.fetchSubscription(),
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
        _expenses = results[7] as List<dynamic>? ?? [];
        _members = results[8] as List<Map<String, dynamic>>? ?? [];
        _unread = results[9] as ({int count, String? senderName})?;
        _subscription = results[10] as Subscription?;
      });
    } catch (_) {}
  }

  Future<void> _loadData() async {
    final familyId = authService.activeFamilyId;
    setState(() {
      _hasFamily = familyId != null;
      _isLoading = true;
      _loadError = false;
    });

    if (familyId == null) {
      setState(() {
        _nextEvents = [];
        _children = [];
        _balance = null;
        _custodyData = null;
        _custodySwaps = [];
        _tasks = [];
        _expenses = [];
        _members = [];
        _unread = null;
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
        familyService.fetchExpenses(),
        familyService.fetchMembers(),
        familyService.fetchChatUnread(),
        familyService.fetchSubscription(),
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
        _expenses = results[7] as List<dynamic>? ?? [];
        _members = results[8] as List<Map<String, dynamic>>? ?? [];
        _unread = results[9] as ({int count, String? senderName})?;
        _subscription = results[10] as Subscription?;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error cargando datos del dashboard: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = true;
      });
    }
  }

  List<FamilyAlert> get _alerts => deriveAlerts(
    expenses: _expenses,
    swaps: _custodySwaps,
    myUserId: authService.currentUser?.id,
    now: DateTime.now(),
  );

  Future<void> _runAlertAction(AlertAction action, FamilyAlert alert) async {
    switch (action) {
      case AlertAction.settle:
        MainScreen.switchTab(context, MainScreen.expensesTab);
      case AlertAction.attachReceipt:
        if (alert.expense != null &&
            await attachReceiptToExpense(context, alert.expense!)) {
          _loadData();
        }
      case AlertAction.requestReceipt:
        if (alert.expense != null) {
          await requestReceiptFromOtherParent(context, alert.expense!);
        }
      case AlertAction.openCalendar:
        MainScreen.switchTab(context, MainScreen.calendarTab);
    }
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
        child: Column(
          children: [
            ValueListenableBuilder<double>(
              valueListenable: _compact,
              builder: (context, c, _) => Container(
                padding: EdgeInsets.fromLTRB(16, 16 - 8 * c, 16, 4 + 4 * c),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    bottom: BorderSide(
                      color:
                          (theme.brightness == Brightness.dark
                                  ? AppTheme.outlineDark
                                  : AppTheme.outlineLight)
                              .withValues(alpha: c),
                    ),
                  ),
                ),
                child: _buildTopBar(context, initial, c),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          bottomInset > 0 ? bottomInset + 120 : 120,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: staggerAll([
                            if (_hasFamily && !_isLoading) ...[
                              _buildFirstSteps(context),
                              const SizedBox(height: 12),
                            ],
                            if (_hasFamily)
                              ..._buildHomeTop(context, theyOwe, iOwe)
                            else
                              _buildNoFamilyCard(),
                            if (_hasFamily) ...[
                              const SizedBox(height: 12),
                              _buildSections(),
                            ],
                            if (_hasFamily && _alerts.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              ..._alerts
                                  .take(3)
                                  .map(
                                    (a) => FamilyAlertCard(
                                      alert: a,
                                      onAction: _runAlertAction,
                                    ),
                                  ),
                            ],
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
                                        currentUserId:
                                            familyService.currentUserId,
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
                            _buildSectionHeader('Próximo evento', null),
                            const SizedBox(height: 12),
                            if (_isLoading)
                              const ShimmerListCard()
                            else if (!_hasFamily)
                              _buildNoFamilyCard()
                            else if (_loadError)
                              _buildLoadErrorCard()
                            else if (_activeEvents.isEmpty)
                              _buildEmptyEventCard()
                            else
                              _buildNextEventCard(_activeEvents.first),
                            const SizedBox(height: 24),
                            _buildToolsInlineHeader(),
                            const SizedBox(height: 12),
                            _buildActionGrid(context),
                            const SizedBox(height: 24),
                            _buildChildrenRow(),
                            const SizedBox(height: 24),
                            _buildSectionHeader('Estado del hogar', null),
                            const SizedBox(height: 12),
                            _buildInsightRow(),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSections() {
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    ).then((_) {
      if (mounted) _loadData();
    });

    return HomeSectionsGrid(
      sections: [
        HomeSection(
          icon: PhosphorIconsRegular.calendarDots,
          label: 'Calendario',
          onTap: () =>
              MainScreen.switchTab(context, MainScreen.calendarTab),
        ),
        HomeSection(
          icon: PhosphorIconsRegular.wallet,
          label: 'Gastos',
          onTap: () =>
              MainScreen.switchTab(context, MainScreen.expensesTab),
        ),
        if (aiFeatureEnabled)
          HomeSection(
            icon: PhosphorIconsRegular.robot,
            label: 'IA',
            onTap: () => MainScreen.openAi(context),
          ),
        HomeSection(
          icon: PhosphorIconsRegular.chatCircle,
          label: 'Mensajes',
          onTap: () =>
              MainScreen.switchTab(context, MainScreen.messagesTab),
        ),
        HomeSection(
          icon: PhosphorIconsRegular.checkCircle,
          label: 'Tareas',
          onTap: () => open(const TasksScreen()),
        ),
        HomeSection(
          icon: PhosphorIconsRegular.fileText,
          label: 'Documentos',
          onTap: () => open(const LegalDocumentsScreen()),
        ),
        HomeSection(
          icon: PhosphorIconsRegular.scroll,
          label: 'Bitácora',
          onTap: () => open(const CustodyHistoryScreen()),
        ),
        HomeSection(
          icon: PhosphorIconsRegular.usersThree,
          label: 'Familia',
          onTap: () => open(const SettingsScreen()),
        ),
      ],
    );
  }

  Widget _buildFirstSteps(BuildContext context) {
    return FirstStepsCard(
      steps: [
        FirstStep(label: 'Familia creada', done: _hasFamily, onTap: () {}),
        FirstStep(
          label: 'Registrar un hijo/a',
          done: _children.isNotEmpty,
          onTap: _promptAddChild,
        ),
        FirstStep(
          label: 'Configurar la custodia',
          done: _custodyData?['arrangement'] != null,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CustodySetupScreen()),
            );
            if (mounted) _loadData();
          },
        ),
        FirstStep(
          label: 'Crear el primer evento',
          done: _activeEvents.isNotEmpty,
          onTap: () =>
              MainScreen.switchTab(context, MainScreen.calendarTab),
        ),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context, String initial, double c) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 42 - 8 * c,
          height: 42 - 8 * c,
          padding: EdgeInsets.all(8 - 2 * c),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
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
                style: AppTypography.display(
                  fontSize: 17 - 2 * c,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                ),
              ),
              ClipRect(
                child: Align(
                  alignment: Alignment.topLeft,
                  heightFactor: 1 - c,
                  child: Opacity(
                    opacity: 1 - c,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _hasFamily
                                  ? AppTheme.secondaryDark
                                  : AppTheme.tertiaryDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _hasFamily ? 'Familia' : 'Sin familia',
                            maxLines: 1,
                            style: AppTypography.sans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _hasFamily
                                  ? (isDark
                                        ? AppTheme.secondaryDark
                                        : AppTheme.secondaryLight)
                                  : (isDark
                                        ? AppTheme.tertiaryDark
                                        : AppTheme.tertiaryLight),
                            ),
                          ),
                          if (_subscription != null &&
                              (_subscription!.hasAiAccess ||
                                  _subscription!.isTrialing))
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark
                                        ? AppTheme.primaryDark
                                        : AppTheme.primaryLight)
                                    .withValues(alpha: isDark ? 0.25 : 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _subscription!.isTrialing
                                    ? 'Trial Plus'
                                    : _subscription!.planDisplayName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppTheme.primaryDark
                                      : AppTheme.primaryLight,
                                ),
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
            isDark ? PhosphorIconsRegular.sun : PhosphorIconsRegular.moon,
            color: isDark ? Colors.amber : AppTheme.onSurfaceVariantLight,
            size: 20,
          ),
          tooltip: 'Cambiar tema claro/oscuro',
        ),
        PopupMenuButton<String>(
          padding: const EdgeInsets.all(AppSpacing.s8),
          tooltip: 'Ajustes de familia',
          icon: Icon(
            PhosphorIconsRegular.dotsThreeVertical,
            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceVariantLight,
            size: 20,
          ),
          onSelected: (value) {
            HapticFeedback.lightImpact();
            switch (value) {
              case 'family_settings':
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                break;
              case 'add_child':
                _promptAddChild();
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'family_settings',
              child: ListTile(
                leading: Icon(PhosphorIconsRegular.usersThree),
                title: Text('Ajustes de Familia'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'add_child',
              child: ListTile(
                leading: Icon(PhosphorIconsRegular.baby),
                title: Text('Registrar hijo/a'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
        TouchableScale(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
          semanticLabel: 'Mi perfil',
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? AppTheme.outlineDark
                      : AppTheme.outlineLight,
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
                            style: AppTypography.sans(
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
                          style: AppTypography.sans(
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
              accent: AppTheme.primaryLight.withValues(alpha: 0.12),
              icon: PhosphorIconsRegular.plus,
              onTap: _promptAddChild,
            );
          }

          if (index == _children.length) {
            return _buildChildPill(
              label: 'Agregar',
              subtitle: 'Nuevo perfil',
              accent: AppTheme.primaryLight.withValues(alpha: 0.12),
              icon: PhosphorIconsRegular.plus,
              onTap: _promptAddChild,
            );
          }

          final child = _children[index];
          final name = child['displayName'] as String? ?? 'Hijo/a';
          final subtitle = _formatChildSubtitle(child);
          final accentColors = [
            AppTheme.primaryLight.withValues(alpha: 0.12),
            AppTheme.errorColor.withValues(alpha: 0.12),
            AppTheme.secondaryLight.withValues(alpha: 0.12),
            AppTheme.tertiaryLight.withValues(alpha: 0.12),
          ];

          return _buildChildPill(
            label: name,
            subtitle: subtitle,
            accent: accentColors[index % accentColors.length],
            heroTag: _childHeroTag(child),
            onTap: () => _showChildDetailsSheet(child),
          );
        },
      ),
    );
  }

  String _childHeroTag(Map<String, dynamic> child) =>
      'child-${child['id'] ?? child['displayName']}';

  void _showChildDetailsSheet(Map<String, dynamic> child) {
    HapticFeedback.lightImpact();
    final name = child['displayName'] as String? ?? 'Hijo/a';
    final birthDate = child['birthDate'] as String? ?? 'No registrada';

    showHeroSheet<void>(
      context: context,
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
                          ? AppTheme.outlineDark
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Hero(
                      tag: _childHeroTag(child),
                      child: Material(
                        type: MaterialType.transparency,
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: isSheetDark
                              ? AppTheme.primaryLight.withValues(alpha: 0.4)
                              : AppTheme.primaryLight.withValues(alpha: 0.12),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'H',
                            style: AppTypography.sans(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isSheetDark
                                  ? AppTheme.primaryDark
                                  : AppTheme.primaryLight,
                            ),
                          ),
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
                            style: AppTypography.sans(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: sheetTheme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Fecha de nacimiento: $birthDate',
                            style: AppTypography.sans(
                              fontSize: 14,
                              color: isSheetDark
                                  ? AppTheme.onSurfaceVariantDark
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
                  leading: Icon(
                    PhosphorIconsRegular.receipt,
                    color: isSheetDark
                        ? AppTheme.secondaryDark
                        : AppTheme.secondaryLight,
                  ),
                  title: const Text(
                    'Registrar gasto asociado',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Crear gasto para $name'),
                  trailing: const Icon(PhosphorIconsRegular.caretRight),
                  onTap: () {
                    Navigator.pop(ctx);
                    MainScreen.switchTab(context, MainScreen.expensesTab);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    PhosphorIconsRegular.firstAidKit,
                    color: isSheetDark
                        ? AppTheme.tertiaryDark
                        : AppTheme.tertiaryLight,
                  ),
                  title: const Text(
                    'Ficha Médica',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Alergias, vacunas y seguro de $name'),
                  trailing: const Icon(PhosphorIconsRegular.caretRight),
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
                  leading: Icon(
                    PhosphorIconsRegular.calendar,
                    color: isSheetDark
                        ? AppTheme.primaryDark
                        : AppTheme.primaryLight,
                  ),
                  title: const Text(
                    'Agenda y traslados',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Ver eventos de $name en el calendario'),
                  trailing: const Icon(PhosphorIconsRegular.caretRight),
                  onTap: () {
                    Navigator.pop(ctx);
                    MainScreen.switchTab(context, MainScreen.calendarTab);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _maybeHero(String? tag, Widget child) => tag == null
      ? child
      : Hero(
          tag: tag,
          child: Material(type: MaterialType.transparency, child: child),
        );

  Widget _buildChildPill({
    required String label,
    required String subtitle,
    required Color accent,
    IconData? icon,
    String? heroTag,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'H';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 165 * MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: AppRadius.br24,
          border: Border.all(
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          ),
        ),
        child: Row(
          children: [
            _maybeHero(
              heroTag,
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
                            ? AppTheme.primaryDark
                            : AppTheme.primaryLight,
                        size: 20,
                      )
                    : Text(
                        initial,
                        style: AppTypography.sans(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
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
                    style: AppTypography.sans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: 12,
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
      ),
    );
  }

  Widget _buildSectionHeader(String title, String? subtitle) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.sans(
              fontSize: 14,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
            ),
          ),
        ],
      ],
    );
  }

  String _nameOf(String? id) {
    if (id == null) return 'el otro padre o madre';
    if (id == authService.currentUser?.id) return 'Tú';
    for (final m in _members) {
      if ((m['userId'] ?? m['id'])?.toString() == id) {
        final n = (m['displayName'] ?? '').toString().trim();
        if (n.isNotEmpty) return n.split(' ').first;
      }
    }
    return 'el otro padre o madre';
  }

  Map<String, dynamic>? get _arrangement =>
      _custodyData?['arrangement'] as Map<String, dynamic>?;

  List<Widget> _buildHomeTop(
    BuildContext context,
    double theyOwe,
    double iOwe,
  ) {
    final now = DateTime.now();
    final myId = authService.currentUser?.id;
    final arr = _arrangement;
    final run = currentCustodyRun(arr, now);
    final firstName = authService.currentUser?.displayName.split(' ').first ?? 'Usuario';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleChildren = _selectedChildId == null
        ? _children
        : _children.where((c) => c['id']?.toString() == _selectedChildId).toList();
    final childNames = visibleChildren
        .map((c) => (c['displayName'] ?? c['name'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final childrenLabel = childNames.isEmpty
        ? 'Custodia actual'
        : 'Custodia de ${childNames.join(' y ')}';
    final type = arr?['arrangement_type']?.toString();
    final days = custodyDaysThisMonth(arr, myId, now);
    final filteredExpenses = _selectedChildId == null
        ? _expenses
        : _expenses.where((e) {
            if (e is! Map) return true;
            final cid = (e['childId'] ?? e['child_id'])?.toString();
            return cid == null || cid.isEmpty || cid == _selectedChildId;
          }).toList();
    final open = openExpenses(filteredExpenses);
    final owed = theyOwe + iOwe;
    final pendingAmount = owed > 0
        ? owed
        : open.fold<double>(0, (t, e) => t + expenseAmount(e));
    String money(double v) => fmtMoney(v, v % 1 == 0 ? 0 : 2);
    void openCalendar() => MainScreen.switchTab(context, MainScreen.calendarTab);
    void goToExpenses() =>
        MainScreen.switchTab(context, MainScreen.expensesTab);

    return [
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s8),
        child: Text(
          'Hola, $firstName',
          style: AppTypography.display(
            fontSize: AppTypography.headline28,
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
          ),
        ),
      ),
      if (_children.isNotEmpty) ...[
        ChildFilterBar(
          children: _children,
          selectedChildId: _selectedChildId,
          onSelected: (id) => setState(() => _selectedChildId = id),
        ),
        const SizedBox(height: 12),
      ],
      if (arr != null && arr['status'] == 'active') ...[
        HomePriorityCard(
          run: run,
          nameOf: _nameOf,
          myUserId: myId,
          childrenLabel: childrenLabel,
          flexibleOrNoTurn: type == 'flexible' || type == 'custom',
          now: now,
          onTap: openCalendar,
        ),
        const SizedBox(height: 12),
      ],
      HomeBalanceCard(
        theyOwe: theyOwe,
        iOwe: iOwe,
        pendingCount: open.length,
        onOpenExpenses: goToExpenses,
      ),
      const SizedBox(height: 12),
      HomeMetricsRow(
        metrics: [
          HomeMetric(
            icon: PhosphorIconsRegular.calendarCheck,
            label: 'Días contigo este mes',
            value: days == null ? '-' : '${days.mine} de ${days.assigned}',
            detail: days == null ? 'Sin turnos fijos' : 'hasta hoy',
            onTap: openCalendar,
          ),
          HomeMetric(
            icon: PhosphorIconsRegular.receipt,
            label: 'Gastos pendientes',
            value: open.isEmpty ? '\$0' : money(pendingAmount),
            detail: open.isEmpty
                ? 'Al día'
                : '${open.length} ${open.length == 1 ? 'solicitud' : 'solicitudes'}',
            onTap: goToExpenses,
          ),
          HomeMetric(
            icon: PhosphorIconsRegular.chatCircleDots,
            label: 'Mensajes sin leer',
            value: _unread == null ? '-' : '${_unread!.count}',
            detail: _unread == null
                ? 'Sin datos'
                : _unread!.count == 0
                ? 'Al día'
                : 'de ${(_unread!.senderName ?? 'el otro padre o madre').split(' ').first}',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const P2pChatScreen()),
              );
              _loadData();
            },
          ),
        ],
      ),
    ];
  }

  Widget _buildNowAndNextSection(BuildContext context) {
    final now = DateTime.now();
    final today = dayOnly(now);
    final run = currentCustodyRun(_arrangement, now);

    final items = <PlanItem>[];
    if (run != null) {
      final mine = run.holderId == authService.currentUser?.id;
      items.add(
        PlanItem(
          PhosphorIconsRegular.arrowsLeftRight,
          mine ? 'Custodia: contigo' : 'Custodia: ${_nameOf(run.holderId)}',
          run.handoffDay == today ? 'Hay entrega hoy' : '',
        ),
      );
    }
    for (final e in _nextEvents.whereType<Map>()) {
      if (isEventCancelled(e) || eventDay(e) != today) continue;
      final time = (e['eventTime'] ?? e['time'] ?? '').toString();
      final loc = (e['location'] ?? '').toString();
      items.add(
        PlanItem(
          PhosphorIconsRegular.calendar,
          (e['title'] ?? 'Evento').toString(),
          [if (time.isNotEmpty) time, if (loc.isNotEmpty) loc].join(' · '),
        ),
      );
    }
    for (final t in _tasks) {
      if (t['status'] == 'completed') continue;
      final due = DateTime.tryParse((t['due_date'] ?? '').toString());
      final isToday = due != null && dayOnly(due.toLocal()) == today;
      if (!isToday && t['priority'] != 'high') continue;
      items.add(
        PlanItem(
          PhosphorIconsRegular.checkCircle,
          (t['title'] ?? 'Tarea').toString(),
          t['priority'] == 'high' ? 'Urgente' : 'Tarea familiar',
        ),
      );
    }

    final milestones = upcomingMilestones(
      events: _nextEvents,
      expenses: _expenses,
      run: run,
      nameOf: _nameOf,
      now: now,
    );

    return TodayPlanCard(
      now: now,
      items: items,
      milestones: milestones,
      onOpenCalendar: () => MainScreen.switchTab(context, MainScreen.calendarTab),
      footer: _buildQuickActionsStrip(context),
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
          backgroundColor: isDark ? AppTheme.surfaceDark : Colors.white,
          borderColor: isDark
              ? AppTheme.outlineDark
              : AppTheme.outlineLight,
          highlightColor: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.95),
          shadowColor: isDark
              ? AppTheme.backgroundDark
              : AppTheme.outlineLight,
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
                  style: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.onSurfaceDark
                        : AppTheme.onSurfaceLight,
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
          icon: PhosphorIconsRegular.creditCard,
          label: 'Gasto',
          iconColor: Theme.of(context).colorScheme.tertiary,
          onTap: () {
            MainScreen.switchTab(context, MainScreen.expensesTab);
          },
        ),
        const SizedBox(width: 8),
        buildPill(
          icon: PhosphorIconsRegular.listPlus,
          label: 'Tarea',
          iconColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasksScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        buildPill(
          icon: PhosphorIconsRegular.arrowsLeftRight,
          label: 'Turno',
          iconColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFFEAB308),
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
      style: AppTypography.sans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
          heroTag: 'modulo-salud',
          icon: PhosphorIconsRegular.firstAidKit,
          title: 'Salud Infantil',
          subtitle: 'Curvas OMS, vacunas y recetas.',
          accent: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
          iconColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MedicalRecordScreen()),
            );
          },
        ),
        _buildActionCard(
          heroTag: 'modulo-escuela',
          icon: PhosphorIconsRegular.graduationCap,
          title: 'Escuela',
          subtitle: 'Circulares, eventos y tareas.',
          accent: isDark ? const Color(0xFF0C2A3A) : const Color(0xFFE0F2FE),
          iconColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SchoolScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: PhosphorIconsRegular.folderOpen,
          title: 'Bóveda Legal',
          subtitle: 'CURP, actas y pólizas médicas.',
          accent: (isDark ? AppTheme.primaryDark : AppTheme.primaryLight).withValues(alpha: isDark ? 0.2 : 0.12),
          iconColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const VaultScreen()),
            );
          },
        ),
        _buildActionCard(
          heroTag: 'modulo-diario',
          icon: PhosphorIconsRegular.bookOpen,
          title: 'Diario Familiar',
          subtitle: 'Hitos, fotos y recuerdos.',
          accent: isDark ? const Color(0xFF2E1F4D) : const Color(0xFFF3EEFF),
          iconColor: isDark ? const Color(0xFFB794F6) : const Color(0xFF7653D6),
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
    String? heroTag,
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
      backgroundColor: isDark ? AppTheme.surfaceDark : Colors.white,
      borderColor: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
      highlightColor: isDark
          ? Colors.white.withValues(alpha: 0.07)
          : Colors.white.withValues(alpha: 0.95),
      shadowColor: isDark ? AppTheme.backgroundDark : AppTheme.outlineLight,
      semanticLabel: '$title. $subtitle',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              heroTag != null
                  ? ModuleHeroIcon(tag: heroTag, icon: icon)
                  : ModuleHeroIcon(tag: 'modulo-$title', icon: icon),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppTheme.onSurfaceDark
                        : AppTheme.onSurfaceLight,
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
            style: AppTypography.sans(
              fontSize: 12,
              height: 1.35,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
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
                  ? AppTheme.surfaceElevatedDark.withValues(alpha: 0.6)
                  : AppTheme.outlineLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary
                      .withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  PhosphorIconsRegular.info,
                  color: theme.colorScheme.tertiary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aún no tienes una familia',
                      style: AppTypography.sans(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toca aquí para crear una o unirte con un código.',
                      style: AppTypography.sans(
                        fontSize: 14,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadErrorCard() {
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
                  color: AppTheme.errorColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.br16,
                ),
                child: Icon(
                  PhosphorIconsRegular.cloudSlash,
                  size: 20,
                  color: AppTheme.errorColor,
                ),
              ),
              AppSpacing.h12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No se pudo cargar tu agenda',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      'Revisa tu conexión e intenta de nuevo.',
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
                foregroundColor: AppTheme.errorColor,
                backgroundColor: AppTheme.errorColor.withValues(alpha: 0.08),
                side: BorderSide(
                  color: AppTheme.errorColor.withValues(alpha: 0.25),
                ),
                minimumSize: const Size(44, 48),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              ),
              icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 20),
              label: Text(
                'Reintentar',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.errorColor,
                ),
              ),
              onPressed: _loadData,
            ),
          ),
        ],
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
                  PhosphorIconsRegular.calendarCheck,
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
              icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 20),
              label: Text(
                'Ir al Calendario',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
              onPressed: () {
                MainScreen.switchTab(context, MainScreen.calendarTab);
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
              ? AppTheme.surfaceElevatedDark.withValues(alpha: 0.6)
              : AppTheme.outlineLight,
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
                      ? AppTheme.primaryLight.withValues(alpha: 0.2)
                      : AppTheme.primaryLight.withValues(alpha: 0.12),
                  borderRadius: AppRadius.br16,
                ),
                child: Icon(
                  PhosphorIconsRegular.calendar,
                  color: isDark
                      ? AppTheme.primaryDark
                      : AppTheme.primaryLight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.sans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$formattedDate${time.toString().isNotEmpty ? ' • $time' : ''}',
                      style: AppTypography.sans(
                        fontSize: 14,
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
          if (location.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.backgroundDark
                    : AppTheme.backgroundLight,
                borderRadius: AppRadius.br16,
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.mapPin,
                    size: 18,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location,
                      style: AppTypography.sans(
                        fontSize: 14,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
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

  Widget _buildInsightRow() {
    return _buildInsightCard(
      title: 'Hijos',
      value: _children.isEmpty
          ? 'Sin perfiles'
          : '${_children.length} activos',
      subtitle: 'Perfiles disponibles en familia',
      accent: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.12),
      icon: PhosphorIconsRegular.heart,
      iconColor: Theme.of(context).colorScheme.tertiary,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SettingsScreen()),
      ),
    );
  }

  Widget _buildInsightCard({
    required String title,
    required String value,
    required String subtitle,
    required Color accent,
    required IconData icon,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final card = Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark
              ? AppTheme.surfaceElevatedDark.withValues(alpha: 0.6)
              : AppTheme.outlineLight,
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
            style: AppTypography.sans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.sans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTypography.sans(
              fontSize: 12,
              height: 1.35,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: '$title: $value',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.br24,
        child: card,
      ),
    );
  }
}

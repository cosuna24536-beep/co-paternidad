import '../widgets/hero_transitions.dart';
import '../widgets/app_custom_icon.dart';
import '../widgets/family_avatar.dart';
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
import '../services/performance_service.dart';
import '../services/remote_config_service.dart';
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
import '../widgets/child_filter_bar.dart';
import '../widgets/child_form_sheet.dart';
import '../widgets/custody_banner.dart';
import '../widgets/expense_receipt_actions.dart';
import '../widgets/family_alert_card.dart';
import '../widgets/home_attention_section.dart';
import '../widgets/home_cards.dart';
import '../widgets/maintenance_banner.dart';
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
  Map<String, Map<String, dynamic>> _medicalByChild = {};
  ({int count, String? senderName})? _unread;
  List<Map<String, dynamic>> _tasks = [];
  bool _checkinEnabled = false;
  bool _hasFamily = false;
  bool _isLoading = true;
  bool _loadError = false;
  bool _initialLoadTraced = false;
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

  Future<Map<String, Map<String, dynamic>>> _fetchMedicalForChildren(
    List<Map<String, dynamic>> children,
  ) async {
    final entries = await Future.wait(
      children.map((c) async {
        final id = c['id']?.toString();
        if (id == null || id.isEmpty) return null;
        final med = await familyService
            .fetchMedical(id)
            .catchError((_) => null);
        return med == null ? null : MapEntry(id, med);
      }),
    );
    return {
      for (final e in entries)
        if (e != null) e.key: e.value,
    };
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
      final children = results[1] as List<Map<String, dynamic>>? ?? [];
      final medicalByChild = await _fetchMedicalForChildren(children);
      if (!mounted) return;
      setState(() {
        _nextEvents = results[0] as List<dynamic>? ?? [];
        _children = children;
        _medicalByChild = medicalByChild;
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
    final shouldTrace = !_initialLoadTraced;
    if (shouldTrace) _initialLoadTraced = true;
    final loadTrace = shouldTrace
        ? await performanceService.startTrace('home_initial_load')
        : null;

    try {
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
          _medicalByChild = {};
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
        final children = results[1] as List<Map<String, dynamic>>? ?? [];
        final medicalByChild = await _fetchMedicalForChildren(children);

        if (!mounted) return;
        setState(() {
          _nextEvents = results[0] as List<dynamic>? ?? [];
          _children = children;
          _medicalByChild = medicalByChild;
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
    } finally {
      await performanceService.stopTrace(loadTrace);
    }
  }

  Future<void> _handleAttentionAction(HomeAttentionItem item) async {
    switch (item.kind) {
      case HomeAttentionKind.expenseToApprove:
        MainScreen.switchTab(context, MainScreen.expensesTab);
      case HomeAttentionKind.unreadMessages:
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const P2pChatScreen()),
        );
        if (mounted) _loadData();
      case HomeAttentionKind.custodyProposal:
      case HomeAttentionKind.custodySwap:
      case HomeAttentionKind.swapTomorrow:
      case HomeAttentionKind.expenseOverdue:
      case HomeAttentionKind.missingReceipt:
        if (item.alert != null) {
          await showFamilyAlertDetail(context, item.alert!, _runAlertAction);
        } else {
          MainScreen.switchTab(context, MainScreen.calendarTab);
        }
    }
  }

  List<dynamic> get _filteredExpenses => _selectedChildId == null
      ? _expenses
      : _expenses.where((e) {
          if (e is! Map) return true;
          final cid = (e['childId'] ?? e['child_id'])?.toString();
          return cid == null || cid.isEmpty || cid == _selectedChildId;
        }).toList();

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
                          children: [
                            ListenableBuilder(
                              listenable: remoteConfigService,
                              builder: (context, _) => MaintenanceBanner(
                                visible: remoteConfigService.maintenanceMode,
                                message: remoteConfigService.maintenanceMessage,
                              ),
                            ),
                            ...staggerAll([
                              if (_hasFamily && !_isLoading) ...[
                                _buildFirstSteps(context),
                                const SizedBox(height: 12),
                              ],
                              if (_hasFamily)
                                ..._buildHomeOrderedSections(context, theyOwe, iOwe)
                              else
                                _buildNoFamilyCard(),
                            ]),
                          ],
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
                ).then((_) {
                  if (mounted) _loadData();
                });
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
          ).then((_) {
            if (mounted) _loadData();
          }),
          semanticLabel: 'Mi perfil',
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? AppTheme.outlineDark
                      : AppTheme.outlineLight,
                ),
              ),
              child: FamilyAvatar(
                variant: FamilyAvatarVariant.resolveAdult(
                  avatarId: authService.currentUser?.avatarId,
                  seed: authService.currentUser?.id ?? initial,
                ),
                radius: 17,
                photoUrl: authService.currentUser?.photoUrl,
                avatarId: authService.currentUser?.avatarId,
                displayName: authService.currentUser?.displayName,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _promptAddChild() async {
    final result = await showChildFormSheet(context);
    if (result == null || !mounted) return;

    final id = await familyService.createChild(
      result.displayName,
      birthDate: result.birthDate,
    );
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
    return formatChildAgeFromRaw(child['birthDate'] ?? child['birth_date']);
  }

  Widget _buildChildrenSection() {
    if (!_hasFamily) {
      return const SizedBox.shrink();
    }
    final palette = AppTheme.of(context);
    final visibleChildren = _selectedChildId == null
        ? _children
        : _children
              .where((c) => c['id']?.toString() == _selectedChildId)
              .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Mis hijos',
                style: AppTypography.display(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
              ),
              onPressed: _promptAddChild,
              icon: Icon(
                PhosphorIconsRegular.plus,
                size: 16,
                color: palette.primary,
              ),
              label: Text(
                'Agregar',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: palette.primary,
                ),
              ),
            ),
          ],
        ),
        AppSpacing.v8,
        if (visibleChildren.isEmpty)
          Material(
            color: palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: BorderSide(color: palette.outline),
            ),
            child: InkWell(
              borderRadius: AppRadius.br24,
              onTap: _promptAddChild,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.plus,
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
                            'Sin perfiles registrados',
                            style: AppTypography.sans(
                              fontSize: AppTypography.label14,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                          AppSpacing.v4,
                          Text(
                            'Toca para añadir a tus hijos y ver sus alertas médicas.',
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
          )
        else
          for (var i = 0; i < visibleChildren.length; i++) ...[
            if (i > 0) AppSpacing.v8,
            Builder(
              builder: (context) {
                final child = visibleChildren[i];
                final cid = child['id']?.toString() ?? '';
                final name =
                    (child['displayName'] ?? child['display_name'] ?? 'Hijo/a')
                        .toString();
                final allergies = extractChildAllergies(_medicalByChild[cid]);
                return HomeChildSummaryCard(
                  name: name,
                  subtitle: _formatChildSubtitle(child),
                  avatarVariant: FamilyAvatarVariant.forChild(
                    name: name,
                    index: i,
                  ),
                  heroTag: _childHeroTag(child),
                  allergies: allergies,
                  onTap: () => _showChildDetailsSheet(child, index: i),
                );
              },
            ),
          ],
      ],
    );
  }

  String _childHeroTag(Map<String, dynamic> child) =>
      'child-${child['id'] ?? child['displayName']}';

  void _showChildDetailsSheet(Map<String, dynamic> child, {int index = 0}) {
    HapticFeedback.lightImpact();
    final name = (child['displayName'] ?? child['display_name'] ?? 'Hijo/a').toString();
    final rawBirthDate = (child['birthDate'] ?? child['birth_date'])?.toString();
    final parsedBirthDate = parseYmd(rawBirthDate);
    final birthDateLabel = parsedBirthDate != null
        ? '${formatDmy(parsedBirthDate)} · ${formatChildAge(parsedBirthDate)}'
        : 'No registrada';
    final childId = child['id']?.toString() ?? '';
    final allergies = extractChildAllergies(_medicalByChild[childId]);

    showHeroSheet<void>(
      context: context,
      builder: (ctx) {
        final sheetTheme = Theme.of(ctx);
        final sheetPalette = AppTheme.of(ctx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: SingleChildScrollView(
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
                      color: sheetPalette.outline,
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
                        child: FamilyAvatar(
                          variant: FamilyAvatarVariant.forChild(
                            name: name,
                            index: index,
                          ),
                          radius: 28,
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
                            'Fecha de nacimiento: $birthDateLabel',
                            style: AppTypography.sans(
                              fontSize: 14,
                              color: sheetPalette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (allergies.isNotEmpty)
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      for (final a in allergies) AllergyAlertBadge(allergy: a),
                    ],
                  )
                else
                  Text(
                    'Alergias: sin registros',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: sheetPalette.onSurfaceVariant,
                    ),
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
                        builder: (_) => MedicalRecordScreen(
                          initialChildId: childId.isEmpty ? null : childId,
                        ),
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
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    PhosphorIconsRegular.pencilSimple,
                    color: sheetPalette.primary,
                  ),
                  title: const Text(
                    'Editar datos',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Actualizar nombre o fecha de nacimiento'),
                  trailing: const Icon(PhosphorIconsRegular.caretRight),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editChild(child);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    PhosphorIconsRegular.trash,
                    color: AppTheme.errorColor,
                  ),
                  title: const Text(
                    'Quitar hijo/a',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.errorColor,
                    ),
                  ),
                  subtitle: const Text('Ocultar de las listas activas'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _removeChild(child);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editChild(Map<String, dynamic> child) async {
    final childId = child['id']?.toString() ?? '';
    if (childId.isEmpty) return;
    final name = (child['displayName'] ?? child['display_name'] ?? '').toString();
    final rawBirthDate = (child['birthDate'] ?? child['birth_date'])?.toString();

    final result = await showChildFormSheet(
      context,
      initialName: name,
      initialBirthDate: rawBirthDate,
      isEditing: true,
    );
    if (result == null || !mounted) return;

    final updated = await familyService.updateChild(
      childId,
      displayName: result.displayName,
      birthDate: result.birthDate,
    );
    if (!mounted) return;
    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datos del hijo/a actualizados')),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron actualizar los datos')),
      );
    }
  }

  Future<void> _removeChild(Map<String, dynamic> child) async {
    final childId = child['id']?.toString() ?? '';
    if (childId.isEmpty) return;
    final name = (child['displayName'] ?? child['display_name'] ?? 'Hijo/a').toString();

    final confirmed = await showDeleteChildConfirmation(
      context,
      childName: name,
    );
    if (!confirmed || !mounted) return;

    HapticFeedback.mediumImpact();
    final deleted = await familyService.deleteChild(childId);
    if (!mounted) return;
    if (deleted) {
      if (_selectedChildId == childId) {
        _selectedChildId = null;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name se quitó de las listas activas')),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo quitar al hijo/a')),
      );
    }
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

  String _nameOf(String? id) => resolveParentName(
    userId: id,
    myUserId: authService.currentUser?.id,
    members: _members,
  );

  String? get _otherParentName => otherParentFirstName(
    myUserId: authService.currentUser?.id,
    members: _members,
  );

  Map<String, dynamic>? get _arrangement =>
      _custodyData?['arrangement'] as Map<String, dynamic>?;

  List<Widget> _buildHomeOrderedSections(
    BuildContext context,
    double theyOwe,
    double iOwe,
  ) {
    final now = DateTime.now();
    final myId = authService.currentUser?.id;
    final arr = _arrangement;
    final run = currentCustodyRun(arr, now);
    final firstName =
        authService.currentUser?.displayName.split(' ').first ?? 'Usuario';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleChildren = _selectedChildId == null
        ? _children
        : _children
              .where((c) => c['id']?.toString() == _selectedChildId)
              .toList();
    final childNames = visibleChildren
        .map((c) => (c['displayName'] ?? c['name'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final childrenLabel = childNames.isEmpty
        ? 'Custodia actual'
        : 'Custodia de ${childNames.join(' y ')}';
    final type = arr?['arrangement_type']?.toString();
    final days = custodyDaysThisMonth(arr, myId, now);
    final filteredExpenses = _filteredExpenses;
    final open = openExpenses(filteredExpenses);
    final owed = theyOwe + iOwe;
    final pendingAmount = owed > 0
        ? owed
        : open.fold<double>(0, (t, e) => t + expenseAmount(e));
    String money(double v) => fmtMoney(v, v % 1 == 0 ? 0 : 2);
    void openCalendar() => MainScreen.switchTab(context, MainScreen.calendarTab);
    void goToExpenses() =>
        MainScreen.switchTab(context, MainScreen.expensesTab);

    final alerts = deriveAlerts(
      expenses: filteredExpenses,
      swaps: _custodySwaps,
      myUserId: myId,
      now: now,
    );
    final attentionItems = buildAttentionItems(
      arrangement: arr,
      swaps: _custodySwaps,
      expenses: filteredExpenses,
      alerts: alerts,
      unread: _unread,
      myUserId: myId,
      nameOf: _nameOf,
      now: now,
      otherParentName: _otherParentName,
    );
    final unreadSender = (_unread?.senderName ?? '').trim();
    final unreadSenderLabel = unreadSender.isNotEmpty
        ? unreadSender.split(RegExp(r'\s+')).first
        : (_otherParentName ?? 'Co-padre');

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
        Builder(
          builder: (_) {
            final resolver = CustodyResolver(
              arrangement: arr,
              myUserId: myId ?? '',
              swaps: _custodySwaps,
            );
            final monday = dayOnly(now).subtract(Duration(days: now.weekday - 1));
            final weekDays = [
              for (var i = 0; i < 7; i++)
                () {
                  final d = monday.add(Duration(days: i));
                  final owner = resolver.ownerOn(d);
                  final prev = resolver.ownerOn(d.subtract(const Duration(days: 1)));
                  final isMine = switch (owner) {
                    DayOwner.me => true,
                    DayOwner.other => false,
                    DayOwner.none => null,
                  };
                  final handover = owner != DayOwner.none &&
                      prev != DayOwner.none &&
                      prev != owner;
                  return (day: d, isMine: isMine, isHandover: handover);
                }(),
            ];
            return HomePriorityCard(
              run: run,
              nameOf: _nameOf,
              myUserId: myId,
              childrenLabel: childrenLabel,
              arrangementLabel: arrangementLabel(arr),
              flexibleOrNoTurn: type == 'flexible' || type == 'custom',
              now: now,
              weekStripDays: weekDays,
              childNames: childNames,
              otherInitial: _otherParentName,
              onTap: openCalendar,
            );
          },
        ),
        const SizedBox(height: 16),
      ] else if (arr == null) ...[
        CustodyBanner(arrangement: null, onRefresh: _loadData),
        const SizedBox(height: 16),
      ],
      HomeAttentionSection(
        items: attentionItems,
        pendingArrangementBanner: arr?['status'] == 'pending'
            ? CustodyBanner(arrangement: arr, onRefresh: _loadData)
            : null,
        checkinCard: _checkinEnabled
            ? CustodyCheckinCard(
                currentUserId: familyService.currentUserId,
                onCheckinUpdated: _loadData,
              )
            : null,
        swapCardBuilder: (swap) => CustodySwapCard(
          swap: swap,
          currentUserId: familyService.currentUserId,
          onActionCompleted: _loadData,
        ),
        onItemAction: _handleAttentionAction,
      ),
      const SizedBox(height: 16),
      HomeBalanceCard(
        theyOwe: theyOwe,
        iOwe: iOwe,
        pendingCount: open.length,
        otherParentName: _otherParentName,
        onOpenExpenses: goToExpenses,
      ),
      const SizedBox(height: 12),
      HomeMetricsRow(
        metrics: [
          HomeMetric(
            icon: PhosphorIconsRegular.calendarCheck,
            customIcon: AppCustomIconId.custodia,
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
                : 'de $unreadSenderLabel',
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
      const SizedBox(height: 20),
      _buildChildrenSection(),
      const SizedBox(height: 20),
      if (_isLoading)
        const ShimmerListCard()
      else if (_loadError)
        _buildLoadErrorCard()
      else
        _buildNowAndNextSection(context),
      const SizedBox(height: 24),
      _buildToolsInlineHeader(),
      const SizedBox(height: 12),
      _buildActionGrid(context),
      const SizedBox(height: 24),
      _buildSectionHeader('Accesos rápidos', null),
      const SizedBox(height: 12),
      _buildSections(),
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
          mine ? 'Custodia: Tú' : 'Custodia: ${_nameOf(run.holderId)}',
          run.handoffDay == today ? 'Hay entrega hoy' : '',
        ),
      );
    }
    for (final e in _activeEvents.whereType<Map>()) {
      if (eventDay(e) != today) continue;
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
      events: _activeEvents,
      expenses: _filteredExpenses,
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
}

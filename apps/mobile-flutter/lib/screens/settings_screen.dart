import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_notice.dart';
import '../widgets/child_form_sheet.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'paywall_screen.dart';
import '../models/plan_pricing.dart';
import '../models/settings_search.dart';
import '../models/settings_summary.dart';
import '../widgets/settings_summary_card.dart';
import 'legal_documents_screen.dart';
import 'medical_record_screen.dart';
import 'school_screen.dart';
import '../models/subscription.dart';
import '../services/purchases_service.dart';
import '../services/pdf_report_service.dart';
import 'package:open_filex/open_filex.dart';
import 'family_setup_screen.dart';
import 'custody_history_screen.dart';
import 'custody_holidays_screen.dart';
import '../services/deep_link_service.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion.dart';
import '../widgets/family_avatar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _codeController = TextEditingController();
  Subscription? _subscription;
  Map<String, ResolvedPlanPrice> _storePrices = const {};
  bool _isLoadingSub = true;
  bool _checkinEnabled = false;

  List<Map<String, dynamic>> _children = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>>? _invites;
  bool _isLoadingFamilyData = false;
  int? _splitPctA;
  bool? _custodyReminder;
  bool _showSwitchFamilyInput = false;

  final _searchController = TextEditingController();
  String _searchQuery = '';
  final Map<String, GlobalKey> _anchors = {
    for (final e in settingsSearchEntries) e.id: GlobalKey(),
  };

  Widget _anchor(String id) => SizedBox.shrink(key: _anchors[id]);

  void _openSearchResult(SettingsSearchEntry entry) {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() => _searchQuery = '');
    final Widget? target = switch (entry.destination) {
      SettingsDestination.school => const SchoolScreen(),
      SettingsDestination.medical => const MedicalRecordScreen(),
      SettingsDestination.documents => const LegalDocumentsScreen(),
      SettingsDestination.anchor => null,
    };
    if (target != null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => target));
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _anchors[entry.id]?.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.05,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Widget _buildSearchField(ThemeData theme) {
    return TextField(
      key: const Key('settings-search-field'),
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onChanged: (v) => setState(() => _searchQuery = v),
      decoration: InputDecoration(
        labelText: 'Buscar en ajustes',
        hintText: 'Ej. plan, invitar, festivos, reporte',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Borrar búsqueda',
                icon: const Icon(PhosphorIconsRegular.x),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
      ),
    );
  }

  List<Widget> _buildSearchResults(ThemeData theme) {
    final results = filterSettingsEntries(
      _searchQuery,
      hasFamily: familyService.familyId != null,
    );
    if (results.isEmpty) {
      return [
        Padding(
          key: const Key('settings-search-empty'),
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Icon(
                  PhosphorIconsRegular.magnifyingGlass,
                  size: 32,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  'No encontramos ajustes con "${_searchQuery.trim()}"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Prueba con otra palabra, por ejemplo plan, invitar o reporte.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    return [
      for (final e in results)
        Card(
          child: ListTile(
            key: Key('settings-result-${e.id}'),
            minVerticalPadding: 12,
            title: Text(e.title),
            subtitle: Text(e.group),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => _openSearchResult(e),
          ),
        ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _loadSubscription();
    _loadCheckinState();
    _loadFamilyData();
  }

  Future<void> _loadCheckinState() async {
    try {
      final checkinOn = await FamilyService().fetchCheckinSettings();
      if (mounted) setState(() => _checkinEnabled = checkinOn);
    } catch (_) {}
  }

  Future<void> _loadFamilyData() async {
    if (familyService.familyId == null) return;
    setState(() => _isLoadingFamilyData = true);
    try {
      final results = await Future.wait([
        familyService.fetchChildren(),
        familyService.fetchMembers(),
        familyService.fetchCustody(),
        familyService.fetchInvites(),
        notificationService.isCustodyReminderEnabled().catchError((_) => true),
      ]);
      if (mounted) {
        final raw = results[2] as Map<String, dynamic>?;
        final custody = (raw?['arrangement'] as Map<String, dynamic>?) ?? raw;
        final pct = custody?['expenseSplitPctA'] ?? custody?['expense_split_pct_a'];
        setState(() {
          _children = results[0] as List<Map<String, dynamic>>;
          _members = results[1] as List<Map<String, dynamic>>;
          _splitPctA = pct is num ? pct.toInt() : null;
          _invites = results[3] as List<Map<String, dynamic>>?;
          _custodyReminder = results[4] as bool;
          _isLoadingFamilyData = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingFamilyData = false);
    }
  }

  Future<void> _showAddChildDialog() async {
    final result = await showChildFormSheet(context);
    if (result == null || !mounted) return;

    final childId = await familyService.createChild(
      result.displayName,
      birthDate: result.birthDate,
    );
    if (!mounted) return;
    if (childId != null) {
      showAppToast(context, 'Hijo/a "${result.displayName}" registrado.');
      _loadFamilyData();
    } else {
      showAppToast(
        context,
        'No fue posible registrar al hijo/a. Revisa tu conexión e inténtalo de nuevo.',
        duration: const Duration(seconds: 5),
      );
    }
  }

  Future<void> _showChildActionsSheet(
    Map<String, dynamic> child,
    int index,
  ) async {
    final childId = child['id']?.toString() ?? '';
    if (childId.isEmpty) return;
    final name = (child['displayName'] ?? child['name'] ?? 'Hijo/a').toString();
    final rawBirthDate = (child['birthDate'] ?? child['birth_date'])
        ?.toString();
    final ageSubtitle = formatChildAgeFromRaw(rawBirthDate);

    await showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        final palette = AppTheme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FamilyAvatar(
                      variant: FamilyAvatarVariant.forChild(
                        name: name,
                        index: index,
                      ),
                      radius: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: AppTypography.display(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            ageSubtitle,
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
                const SizedBox(height: 12),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    PhosphorIconsRegular.pencilSimple,
                    color: palette.primary,
                  ),
                  title: const Text(
                    'Editar datos',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Actualizar nombre o fecha de nacimiento',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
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
                    showAppToast(
                      context,
                      updated != null
                          ? 'Datos de ${result.displayName} actualizados.'
                          : 'No se pudieron actualizar los datos. Inténtalo de nuevo.',
                      duration: Duration(seconds: updated != null ? 3 : 5),
                    );
                    if (updated != null) _loadFamilyData();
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
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await showDeleteChildConfirmation(
                      context,
                      childName: name,
                    );
                    if (!confirmed || !mounted) return;
                    HapticFeedback.mediumImpact();
                    final ok = await familyService.deleteChild(childId);
                    if (!mounted) return;
                    showAppToast(
                      context,
                      ok
                          ? '$name se quitó de las listas activas.'
                          : 'No se pudo quitar al hijo/a. Inténtalo de nuevo.',
                      duration: Duration(seconds: ok ? 3 : 5),
                    );
                    if (ok) _loadFamilyData();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleCheckin(bool value) async {
    try {
      await FamilyService().updateCheckinSettings(value);
      if (mounted) {
        setState(() => _checkinEnabled = value);
        showAppToast(
          context,
          value
              ? 'Registro de entrega y recepción activado.'
              : 'Registro de entrega y recepción desactivado.',
        );
      }
    } catch (e) {
      if (mounted) {
        showAppToast(
          context,
          'No se pudo cambiar el ajuste. Inténtalo de nuevo.',
          duration: const Duration(seconds: 5),
        );
      }
    }
  }

  Future<void> _loadSubscription() async {
    try {
      final sub = await familyService.fetchSubscription();
      Map<String, ResolvedPlanPrice> storePrices = const {};
      try {
        storePrices = await purchasesService.loadResolvedPlanPrices();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _subscription = sub;
          if (storePrices.isNotEmpty) {
            _storePrices = storePrices;
          }
          _isLoadingSub = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingSub = false);
      }
    }
  }

  /// Precio del plan activo desde la tienda (o fallback MXN si no respondió).
  double? _currentPlanPrice() {
    final id = (_subscription?.planId ?? '').toLowerCase();
    final yearly = id.contains('year') || id.contains('annual');
    String? planKey;
    if (id.contains('plus')) {
      planKey = yearly ? 'plus_yearly' : 'plus_monthly';
    } else if (id.contains('essential') || id.contains('esencial')) {
      planKey = yearly ? 'essential_yearly' : 'essential';
    }
    if (planKey == null) return null;
    return _storePrices[planKey]?.numericPrice ??
        ResolvedPlanPrice.fromPackageOrFallback(planKey, null).numericPrice;
  }

  /// Registra el costo de la suscripción como gasto compartido para que el
  /// balance 50/50 existente haga el resto. No procesa pagos.
  Future<void> _splitSubscriptionCost() async {
    final price = _currentPlanPrice();
    final messenger = ScaffoldMessenger.of(context);
    if (price == null) {
      showAppToastVia(
        messenger,
        'No se pudo determinar el precio del plan. Inténtalo de nuevo más tarde.',
        duration: const Duration(seconds: 5),
      );
      return;
    }
    final planName = _subscription?.planDisplayName ?? 'CoParenting MX';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dividir el costo 50/50'),
        content: Text(
          'Se registrará un gasto de \$${price.toStringAsFixed(0)} MXN ($planName) en tus Gastos. '
          'El balance mostrará que el otro adulto te debe la mitad: '
          '\$${(price / 2).toStringAsFixed(0)} MXN. La app no cobra ni mueve dinero.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Registrar gasto'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final children = await familyService.fetchChildren();
    if (children.isEmpty) {
      showAppToastVia(
        messenger,
        'Registra primero un hijo en la familia para crear el gasto.',
        duration: const Duration(seconds: 5),
      );
      return;
    }
    final ok = await familyService.createExpense(
      childId: children.first['id'].toString(),
      description: 'Suscripción CoParenting MX ($planName)',
      amountMXN: price,
    );
    showAppToastVia(
      messenger,
      ok
          ? 'Gasto registrado. Revísalo en Gastos.'
          : 'No se pudo registrar el gasto. Inténtalo de nuevo.',
      duration: Duration(seconds: ok ? 3 : 5),
    );
  }

  Future<void> _openPlans() async {
    final subscription = await familyService.fetchSubscription();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaywallScreen(subscription: subscription),
      ),
    );
    if (mounted) {
      _loadSubscription();
    }
  }

  Future<void> _revokeInvite(InviteInfo invite) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revocar invitación'),
        content: Text(
          'El código ${invite.maskedCode} dejará de funcionar. Puedes crear otro cuando quieras.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Revocar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final done = await familyService.revokeInvite(invite.ref);
    if (!mounted) return;
    showAppToast(
      context,
      done ? 'Invitación revocada.' : 'No se pudo revocar. Intenta de nuevo.',
    );
    if (done) _loadFamilyData();
  }

  void _generateInvite() async {
    if (familyService.familyId == null) {
      showAppToast(
        context,
        'Primero crea una familia antes de invitar a alguien.',
        duration: const Duration(seconds: 5),
      );
      return;
    }

    final code = await familyService.generateInviteCode();
    if (mounted) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      if (code != null) {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
            title: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.envelopeOpen,
                  color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                ),
                SizedBox(width: 8),
                Text('Código de Invitación'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Comparte este código con el otro progenitor o tutor para unirse a tu espacio familiar:',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.surfaceElevatedDark
                        : AppTheme.backgroundLight,
                    borderRadius: AppRadius.br12,
                    border: Border.all(
                      color: isDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  child: Center(
                    child: SelectableText(
                      code,
                      style: AppTypography.mono(
                        fontSize: AppTypography.title22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                        color: isDark
                            ? AppTheme.onSurfaceDark
                            : AppTheme.onSurfaceLight,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'El código es válido por 48 horas.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cerrar'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'whatsapp');
                  final message = DeepLinkService.buildInviteMessage(code);
                  final whatsappUrl = Uri.parse(
                    'whatsapp://send?text=${Uri.encodeComponent(message)}',
                  );
                  try {
                    if (await canLaunchUrl(whatsappUrl)) {
                      await launchUrl(whatsappUrl);
                    } else {
                      await SharePlus.instance.share(
                        ShareParams(
                          text: message,
                          subject: 'Invitación a CoParenting MX',
                        ),
                      );
                    }
                  } catch (_) {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: message,
                        subject: 'Invitación a CoParenting MX',
                      ),
                    );
                  }
                },
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 20),
                label: const Text('WhatsApp'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.whatsappGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'direct_link');
                  final messenger = ScaffoldMessenger.of(context);
                  final directUrl = DeepLinkService.getDirectJoinUrl(code);
                  await Clipboard.setData(ClipboardData(text: directUrl));
                  HapticFeedback.lightImpact();
                  showAppToastVia(
                    messenger,
                    'Enlace directo copiado al portapapeles.',
                  );
                },
                icon: const Icon(PhosphorIconsRegular.link, size: 20),
                label: const Text('Enlace'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'manual_code');
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: code));
                  HapticFeedback.lightImpact();
                  showAppToastVia(
                    messenger,
                    'Código copiado al portapapeles.',
                  );
                },
                icon: const Icon(PhosphorIconsRegular.copy, size: 20),
                label: const Text('Copiar'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
              ),
            ],
          ),
        );
      } else {
        showAppToast(
          context,
          'No se pudo generar el código de invitación. Inténtalo de nuevo.',
          duration: const Duration(seconds: 5),
        );
      }
    }
  }

  void _joinFamily() async {
    final code = _codeController.text.trim();
    if (code.length != 8) {
      showAppToast(
        context,
        'El código debe tener 8 caracteres. Revísalo e inténtalo de nuevo.',
        duration: const Duration(seconds: 5),
      );
      return;
    }

    final success = await familyService.joinFamily(code);
    if (mounted) {
      showAppToast(
        context,
        success
            ? 'Te uniste a la familia.'
            : 'No se pudo unir. Verifica el código e inténtalo de nuevo.',
        duration: Duration(seconds: success ? 3 : 5),
      );
      if (success) {
        _codeController.clear();
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 26,
              height: 26,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Ajustes de Familia',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              PhosphorIconsRegular.bell,
              color: theme.colorScheme.onSurface,
            ),
            tooltip: 'Centro de actividad',
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          bottomInset > 0 ? bottomInset + 48 : 48,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchField(theme),
            const SizedBox(height: 16),
            if (_searchQuery.trim().isNotEmpty)
              ..._buildSearchResults(theme)
            else
              ...staggerAll([
                if (familyService.familyId != null && !_isLoadingSub) ...[
                  SettingsSummaryCard(
                    summary: buildSettingsSummary(
                      familyName: null,
                      subscription: _subscription,
                      children: _children,
                      members: _members,
                      splitPctA: _splitPctA,
                      darkTheme: themeService.isDarkMode,
                      custodyReminder: _custodyReminder,
                      invites: _invites,
                    ),
                    onInvite: _generateInvite,
                    onRevoke: _revokeInvite,
                  ),
                  const SizedBox(height: 16),
                ],
                _anchor('familia'),
                const Text(
                  'Administración de Familia',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (familyService.familyId == null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceElevatedDark
                          : AppTheme.surfaceLight,
                      borderRadius: AppRadius.br24,
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.s12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppTheme.warningBgDark
                                : AppTheme.warningBgLight,
                            borderRadius: AppRadius.br12,
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.tertiaryLight
                                  : AppTheme.tertiaryLight.withValues(
                                      alpha: 0.14,
                                    ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.warning,
                                color: isDark
                                    ? AppTheme.tertiaryDark
                                    : AppTheme.tertiaryLight,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Aún no tienes una familia configurada',
                                      style: AppTypography.sans(
                                        fontWeight: FontWeight.w600,
                                        fontSize: AppTypography.label14,
                                        color: isDark
                                            ? AppTheme.onSurfaceDark
                                            : AppTheme.warningTextLight,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.s4),
                                    Text(
                                      'Crea tu espacio familiar o únete con el código de invitación del otro progenitor en un flujo guiado.',
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        color: isDark
                                            ? AppTheme.onSurfaceVariantDark
                                            : AppTheme.warningTextLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FamilySetupScreen(
                                  isDismissible: true,
                                ),
                              ),
                            );
                            if (mounted) {
                              setState(() {});
                              _loadFamilyData();
                            }
                          },
                          icon: const Icon(
                            PhosphorIconsRegular.usersThree,
                            size: 20,
                          ),
                          label: const Text(
                            'Configurar o Unirme a una Familia',
                          ),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  _buildActiveFamilyManagementCard(theme, isDark),
                ],
                const SizedBox(height: 24),
                _anchor('suscripcion'),
                const Text(
                  'Suscripción',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildSubscriptionCard(theme, isDark),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 8),
                _anchor('reportes'),
                const Text(
                  'Reportes y Documentación de Apoyo',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: Icon(
                      PhosphorIconsRegular.fileText,
                      color: AppTheme.primaryLight,
                    ),
                    title: const Text('Exportar Reporte de Gastos (PDF)'),
                    subtitle: const Text(
                      'Genera un documento claro y ordenado para apoyo y transparencia entre progenitores',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.downloadSimple),
                    onTap: _exportCertifiedReport,
                  ),
                ),
                const SizedBox(height: 8),
                _anchor('expediente'),
                Card(
                  child: ListTile(
                    leading: Icon(
                      PhosphorIconsRegular.clockCounterClockwise,
                      color: AppTheme.secondaryDark,
                    ),
                    title: const Text('Expediente de Custodia y Turnos (PDF)'),
                    subtitle: const Text(
                      'Bitácora oficial de puntualidad, entregas y acuerdos mutuos con sellos de tiempo y hashes SHA-256',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CustodyHistoryScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 8),
                _anchor('checkin'),
                const Text(
                  'Funciones familiares compartidas',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                  child: SwitchListTile.adaptive(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryDark.withValues(alpha: 0.12),
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.mapPin,
                        color: AppTheme.secondaryDark,
                      ),
                    ),
                    title: const Text(
                      'Registro de entrega y recepción',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Función opcional: registra la hora de llegada al punto de encuentro y confirmación mutua',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _checkinEnabled,
                    onChanged: (val) => _toggleCheckin(val),
                  ),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionCard(ThemeData theme, bool isDark) {
    if (_isLoadingSub) {
      return Container(
        height: 100,
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : Colors.white,
          borderRadius: AppRadius.br24,
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final sub = _subscription;
    final planName = sub?.planDisplayName ?? 'Plan Gratuito';
    final statusBadge = sub?.statusBadgeLabel ?? 'Sin suscripción activa';
    final isPlus = sub?.hasAiAccess ?? false;
    final isTrial = sub?.isTrialing ?? false;

    final planAccent = isDark ? AppTheme.primaryDark : AppTheme.primaryLight;
    final badgeColor = isTrial
        ? planAccent
        : (sub?.hasAccess ?? false)
        ? AppTheme.secondaryLight
        : AppTheme.onSurfaceVariantLight;

    final badgeBg = isTrial
        ? planAccent.withValues(alpha: 0.12)
        : (sub?.hasAccess ?? false)
        ? AppTheme.secondaryLight.withValues(alpha: 0.12)
        : (isDark ? AppTheme.outlineDark : AppTheme.backgroundLight);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: (isPlus || isTrial)
              ? planAccent.withValues(alpha: 0.35)
              : (isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
          width: (isPlus || isTrial) ? 1.5 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.br24,
          onTap: _openPlans,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (isPlus || isTrial)
                            ? planAccent.withValues(alpha: 0.12)
                            : AppTheme.primaryLight.withValues(alpha: 0.1),
                        borderRadius: AppRadius.br16,
                      ),
                      child: Icon(
                        (isPlus || isTrial)
                            ? PhosphorIconsRegular.sparkle
                            : PhosphorIconsRegular.crown,
                        color: (isPlus || isTrial)
                            ? planAccent
                            : AppTheme.primaryLight,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                planName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: AppRadius.br12,
                            ),
                            child: Text(
                              statusBadge,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      PhosphorIconsRegular.caretRight,
                      color: AppTheme.onSurfaceVariantLight,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  sub?.planBenefitsSummary ??
                      'Esencial desde ${(_storePrices['essential'] ?? ResolvedPlanPrice.fromPackageOrFallback('essential', null)).displayPrice}/mes · Asistente IA y finanzas familiares 50/50',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
                if (isTrial && sub != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: AppRadius.br12,
                    child: LinearProgressIndicator(
                      value: (sub.trialDaysLeft / 7.0).clamp(0.0, 1.0),
                      backgroundColor: isDark
                          ? AppTheme.outlineDark
                          : planAccent.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(planAccent),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${sub.trialDaysLeft} de 7 días de prueba restantes',
                    style: AppTypography.mono(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w600,
                      color: planAccent,
                    ),
                  ),
                ],
                if (sub?.status == 'active') ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _splitSubscriptionCost,
                      icon: const Icon(
                        PhosphorIconsRegular.gitBranch,
                        size: 18,
                      ),
                      label: const Text('Dividir el costo 50/50'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportCertifiedReport() async {
    showModalBottomSheet(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r32),
        ),
      ),
      builder: (ctx) {
        final sheetTheme = Theme.of(ctx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
                      borderRadius: AppRadius.br12,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.chartBar,
                      color: isSheetDark
                          ? AppTheme.primaryDark
                          : AppTheme.primaryLight,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Reporte Informativo de Gastos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: sheetTheme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Documentación informativa de apoyo familiar y transparencia de cuentas. No tiene validez oficial por ley ni sustituye resoluciones judiciales.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isSheetDark
                        ? AppTheme.onSurfaceVariantDark
                        : Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? AppTheme.primaryLight.withValues(alpha: 0.4)
                          : Colors.indigo.shade50,
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.downloadSimple,
                      color: isSheetDark
                          ? AppTheme.primaryDark
                          : AppTheme.primaryLight,
                    ),
                  ),
                  title: Text(
                    'Descargar en el dispositivo',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Guarda el PDF directamente en tu carpeta de Descargas',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    showAppToastVia(messenger, 'Preparando datos...', duration: const Duration(seconds: 2));
                    try {
                      final expenses = await familyService.fetchExpenses();
                      final balance = await familyService
                          .fetchExpensesBalance();
                      final children = await familyService.fetchChildren();
                      messenger.hideCurrentSnackBar();
                      showAppToastVia(messenger, 'Generando PDF...', duration: const Duration(seconds: 3));
                      final childName = children.isNotEmpty
                          ? (children.first['displayName'] as String? ??
                                'Hijo/a')
                          : 'Familia';

                      final castedExpenses = expenses
                          .whereType<Map<String, dynamic>>()
                          .toList();

                      final path = await PdfReportService()
                          .downloadExpensesReportToDevice(
                            familyName:
                                await familyService.fetchFamilyName() ??
                                'Familia CoParenting MX',
                            expenses: castedExpenses,
                            balance: balance,
                            childName: childName,
                          );

                      if (mounted && path != null) {
                        showAppToastVia(
                          messenger,
                          'Reporte guardado en Descargas.',
                          duration: const Duration(seconds: 6),
                          action: SnackBarAction(
                            label: 'Abrir',
                            onPressed: () {
                              OpenFilex.open(path);
                            },
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        showAppToastVia(
                          messenger,
                          'No se pudo guardar el reporte. Inténtalo de nuevo en unos minutos.',
                          duration: const Duration(seconds: 5),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? AppTheme.primaryLight.withValues(alpha: 0.4)
                          : Colors.blue.shade50,
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.shareNetwork,
                      color: isSheetDark ? AppTheme.primaryDark : Colors.blue,
                    ),
                  ),
                  title: Text(
                    'Compartir PDF / Imprimir',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Enviar a través de correo, Drive u otra aplicación',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    showAppToastVia(messenger, 'Generando reporte informativo...', duration: const Duration(seconds: 2));
                    try {
                      final expenses = await familyService.fetchExpenses();
                      final balance = await familyService
                          .fetchExpensesBalance();
                      final children = await familyService.fetchChildren();
                      final childName = children.isNotEmpty
                          ? (children.first['displayName'] as String? ??
                                'Hijo/a')
                          : 'Familia';

                      final castedExpenses = expenses
                          .whereType<Map<String, dynamic>>()
                          .toList();

                      await PdfReportService().generateAndShareExpensesReport(
                        familyName:
                            await familyService.fetchFamilyName() ??
                            'Familia CoParenting MX',
                        expenses: castedExpenses,
                        balance: balance,
                        childName: childName,
                      );
                    } catch (e) {
                      if (mounted) {
                        showAppToastVia(
                          messenger,
                          'No se pudo generar el reporte. Inténtalo de nuevo en unos minutos.',
                          duration: const Duration(seconds: 5),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? AppTheme.trialBadgeBgDark.withValues(alpha: 0.45)
                          : Colors.indigo.shade50,
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.scales,
                      color: isSheetDark
                          ? AppTheme.trialBadgeFgDark
                          : Colors.indigo,
                    ),
                  ),
                  title: Text(
                    'Expediente para abogado o mediador',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Plus · Gastos, acuerdos, eventos y chat con huella de integridad',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);
                    showAppToastVia(messenger, 'Generando expediente...', duration: const Duration(seconds: 2));
                    try {
                      final data = await familyService.fetchDossier();
                      messenger.hideCurrentSnackBar();
                      showAppToastVia(messenger, 'Verificando huella de integridad...', duration: const Duration(seconds: 2));
                      if ((data['integrityHash'] ?? '').toString().isEmpty) {
                        throw Exception(
                          'el expediente no trae huella de integridad',
                        );
                      }
                      await PdfReportService().generateAndShareDossier(data);
                    } catch (e) {
                      if (!mounted) return;
                      final needsPlus = e.toString().contains(
                        'plus_access_required',
                      );
                      showAppToastVia(
                        messenger,
                        needsPlus
                            ? 'El expediente es parte del plan Plus.'
                            : 'No se pudo generar el expediente. Inténtalo de nuevo en unos minutos.',
                        duration: const Duration(seconds: 6),
                        action: needsPlus
                            ? SnackBarAction(
                                label: 'Ver planes',
                                onPressed: () => navigator.push(
                                  MaterialPageRoute(
                                    builder: (_) => const PaywallScreen(),
                                  ),
                                ),
                              )
                            : null,
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveFamilyManagementCard(ThemeData theme, bool isDark) {
    final borderCol = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;
    final cardBg = isDark ? AppTheme.surfaceElevatedDark : Colors.white;
    final surfaceElevated = isDark
        ? AppTheme.surfaceElevatedDark
        : AppTheme.backgroundLight;
    final coParentMember = _members.firstWhere(
      (m) =>
          (m['user_id'] ?? m['userId'] ?? '').toString() !=
          (familyService.currentUserId ?? ''),
      orElse: () => {},
    );
    final hasCoParent = coParentMember.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: AppRadius.br16,
        border: Border.all(color: borderCol),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera: Estatus sincronizado
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: AppRadius.br12,
                  border: Border.all(color: borderCol),
                ),
                child: Icon(
                  PhosphorIconsRegular.usersThree,
                  color: AppTheme.primaryDark,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Espacio Familiar Activo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryLight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasCoParent
                              ? 'Progenitores vinculados (2 de 2)'
                              : 'Esperando vinculación del otro progenitor',
                          style: TextStyle(
                            fontSize: 12,
                            color: hasCoParent
                                ? (isDark
                                      ? AppTheme.secondaryDark
                                      : AppTheme.alertCoralTextLight)
                                : (isDark
                                      ? AppTheme.tertiaryDark
                                      : AppTheme.warningTextLight),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: borderCol, height: 1),
          const SizedBox(height: 12),

          // Sección de Hijos
          _anchor('hijos'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hijos registrados (${_children.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
              ),
              TextButton.icon(
                onPressed: _showAddChildDialog,
                icon: const Icon(PhosphorIconsRegular.plus, size: 16),
                label: const Text(
                  'Agregar hijo',
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_isLoadingFamilyData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (_children.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: surfaceElevated,
                borderRadius: AppRadius.br12,
              ),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.info,
                    size: 18,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'No hay hijos registrados aún.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _showAddChildDialog,
                    child: Text(
                      'Registrar ahora',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.primaryDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _children.asMap().entries.map((entry) {
                final idx = entry.key;
                final child = entry.value;
                final name = (child['displayName'] ?? child['name'] ?? 'Hijo')
                    .toString();
                return Material(
                  color: surfaceElevated,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.br12,
                    side: BorderSide(color: borderCol),
                  ),
                  child: InkWell(
                    borderRadius: AppRadius.br12,
                    onTap: () => _showChildActionsSheet(child, idx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FamilyAvatar(
                            variant: FamilyAvatarVariant.forChild(
                              name: name,
                              index: idx,
                            ),
                            radius: 14,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            PhosphorIconsRegular.pencilSimple,
                            size: 13,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 16),
          Divider(color: borderCol, height: 1),
          const SizedBox(height: 12),

          // Co-padres / Miembros
          _anchor('miembros'),
          Text(
            'Miembros en este espacio',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppTheme.onSurfaceVariantDark
                  : AppTheme.onSurfaceVariantLight,
            ),
          ),
          const SizedBox(height: 8),
          if (_members.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _members.map((m) {
                final memberName =
                    (m['displayName'] ??
                            m['display_name'] ??
                            m['email'] ??
                            'Progenitor')
                        .toString();
                final seed = (m['userId'] ?? m['user_id'] ?? memberName)
                    .toString();
                final photo = (m['photoUrl'] ?? m['photo_url'])?.toString();
                final avatarId = (m['avatarId'] ?? m['avatar_id'])?.toString();
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceElevated,
                    borderRadius: AppRadius.br12,
                    border: Border.all(color: borderCol),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FamilyAvatar(
                        variant: FamilyAvatarVariant.resolveAdult(
                          avatarId: avatarId,
                          seed: seed,
                        ),
                        radius: 14,
                        photoUrl: photo,
                        avatarId: avatarId,
                        displayName: memberName,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        memberName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],

          // Estado del co-padre si falta
          if (!hasCoParent)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.surfaceElevatedDark
                    : AppTheme.warningBgLight,
                borderRadius: AppRadius.br12,
                border: Border.all(
                  color: isDark
                      ? AppTheme.tertiaryLight.withValues(alpha: 0.5)
                      : AppTheme.tertiaryLight.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.userPlus,
                    color: isDark
                        ? AppTheme.tertiaryDark
                        : AppTheme.tertiaryLight,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invita al otro progenitor',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: isDark
                                ? Colors.white
                                : AppTheme.warningTextLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Comparte tu código o enlace directo para coordinar sin intermediarios.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.warningTextLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Botón destacado: Invitar al co-padre / Generar código
          _anchor('invitar'),
          Material(
            color: surfaceElevated,
            borderRadius: AppRadius.br16,
            child: InkWell(
              borderRadius: AppRadius.br16,
              onTap: _generateInvite,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryDark.withValues(alpha: 0.15),
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.shareNetwork,
                        color: AppTheme.primaryDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Invitar a la familia / Otro progenitor',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Generar código o enlace de WhatsApp',
                            style: TextStyle(
                              fontSize: 12,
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
          ),

          const SizedBox(height: 8),

          // Botón secundario: Ajustar régimen de custodia
          _anchor('regimen'),
          Material(
            color: surfaceElevated,
            borderRadius: AppRadius.br16,
            child: InkWell(
              borderRadius: AppRadius.br16,
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CustodyHolidaysScreen(),
                  ),
                );
                if (mounted) _loadFamilyData();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryLight.withValues(alpha: 0.15),
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.calendarDots,
                        color: AppTheme.secondaryLight,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Régimen y Días Festivos',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Configurar alternancia de festivos y turnos',
                            style: TextStyle(
                              fontSize: 12,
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
          ),

          const SizedBox(height: 12),

          // Zona discreta para cambiar de familia
          _anchor('cambiar_familia'),
          if (!_showSwitchFamilyInput)
            Center(
              child: TextButton(
                onPressed: () {
                  setState(() => _showSwitchFamilyInput = true);
                },
                child: Text(
                  '¿Deseas cambiar o unirte a otro espacio familiar?',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ),
            )
          else ...[
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceElevated,
                borderRadius: AppRadius.br16,
                border: Border.all(color: borderCol),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Unirse a otra familia con código:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(tooltip: 'Cerrar', 
                        icon: const Icon(PhosphorIconsRegular.x, size: 20),
                        onPressed: () =>
                            setState(() => _showSwitchFamilyInput = false),
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _codeController,
                    decoration: const InputDecoration(
                      labelText: 'Código de 8 caracteres',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    maxLength: 8,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      _joinFamily();
                      _loadFamilyData();
                    },
                    child: const Text('Cambiar y Unirse'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

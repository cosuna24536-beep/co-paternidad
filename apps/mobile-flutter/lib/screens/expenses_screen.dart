import 'package:animations/animations.dart';
import '../widgets/hero_transitions.dart';
import '../widgets/app_notice.dart';
import '../widgets/success_check.dart';
import '../widgets/app_custom_icon.dart';
import '../widgets/app_illustration.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../utils/money.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/coach_mark.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_store.dart';
import '../models/number_input.dart';
import '../models/expense_logic.dart';
import '../models/expense_reminder.dart';
import '../models/expense_summary.dart';
import '../models/expense_timeline.dart';
import '../widgets/expense_reminder_sheet.dart';
import '../widgets/expense_detail_sheet.dart';
import '../widgets/expense_sheet_parts.dart';
import '../widgets/expense_state_summary_row.dart';
import '../models/home_summary.dart';
import '../services/notification_priming.dart';
import '../services/notification_service.dart';
import '../services/onboarding_service.dart';
import '../services/pdf_report_service.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/family_file_opener.dart';
import '../services/haptic_feedback_service.dart';
import '../services/analytics_service.dart';
import '../services/play_services.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/error_retry_card.dart';
import '../widgets/expense_receipt_actions.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/child_filter_bar.dart';
import '../widgets/filter_chips_bar.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/receipt_hero.dart';
import '../widgets/split_donut.dart';
import '../widgets/status_badge.dart';
import '../widgets/expense_chart.dart';
import 'expense_form_screen.dart';
import 'paywall_screen.dart';
import '../widgets/app_motion.dart';
import '../widgets/micro_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/app_tabs.dart';

enum ExpenseTab { all, pending, settled }

enum ExpenseStatusFilter { paid, pending, overdue, draft }

enum ExpenseView { balance, category }

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  /// Lo registra la pestana Gastos mientras esta montada; el boton central
  /// de la barra (MainScreen) lo usa para abrir el formulario de gasto.
  static VoidCallback? openAddExpense;

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  bool _isBalanceVisible = true;
  bool _isLoading = true;
  // El boton central de la barra pidio registrar gasto antes de terminar la carga.
  bool _pendingAdd = false;
  List<dynamic> _expenses = [];
  double? _balanceFrom;
  Set<String>? _knownExpenseIds;
  Set<String> _newExpenseIds = <String>{};
  List<Map<String, dynamic>> _children = [];
  String? _selectedChildId;
  Map<String, dynamic>? _balance;
  String? _otherParentName;
  // Split % for party A from active custody arrangement (default 50)
  int _custodySplitPctA = 50;
  Timer? _autoRefreshTimer;
  ExpenseTab _tab = ExpenseTab.all;
  ExpenseStatusFilter? _statusFilter;
  ExpenseView _view = ExpenseView.balance;
  ExpenseDraft? _draft;

  bool _isSettledExpense(dynamic e) => isExpenseSettled(e as Map);

  List<dynamic> get _visibleExpenses => _expenses.where((e) {
    if (_selectedChildId != null && e is Map) {
      final cid = (e['childId'] ?? e['child_id'])?.toString();
      if (cid != null && cid.isNotEmpty && cid != _selectedChildId) {
        return false;
      }
    }
    final isPriv = e is Map && expenseIsPrivate(e);
    if (isPriv && (_tab != ExpenseTab.all || _statusFilter != null)) {
      return false;
    }
    final settled = _isSettledExpense(e);
    if (_statusFilter == ExpenseStatusFilter.draft) return false;
    if (_tab == ExpenseTab.pending && settled) return false;
    if (_tab == ExpenseTab.settled && !settled) return false;
    if (_statusFilter == ExpenseStatusFilter.paid && !settled) return false;
    if (_statusFilter == ExpenseStatusFilter.pending && settled) {
      return false;
    }
    if (_statusFilter == ExpenseStatusFilter.overdue &&
        !isExpenseOverdue(e as Map, DateTime.now())) {
      return false;
    }
    return true;
  }).toList();

  /// El borrador solo se lista sin filtros de estado ni pestañas de pagado.
  bool get _showDraftInList =>
      _draft != null &&
      _tab != ExpenseTab.settled &&
      (_statusFilter == null || _statusFilter == ExpenseStatusFilter.draft);

  int get _shownCount => _visibleExpenses.length + (_showDraftInList ? 1 : 0);
  int get _totalCount => _expenses.length + (_draft != null ? 1 : 0);

  Future<void> _reloadDraft() async {
    final familyId = familyService.familyId;
    if (familyId == null) return;
    final d = await ExpenseDraftStore.load(familyId);
    if (!mounted) return;
    setState(() => _draft = d);
  }

  @override
  void initState() {
    super.initState();
    ExpensesScreen.openAddExpense = _requestAddExpense;
    _loadExpenses();
    // Auto-refresh pasivo en segundo plano optimizado para batería (60 segundos)
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _silentReloadExpenses();
    });
  }

  @override
  void dispose() {
    if (ExpensesScreen.openAddExpense == _requestAddExpense) {
      ExpensesScreen.openAddExpense = null;
    }
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _requestAddExpense() {
    if (_isLoading) {
      _pendingAdd = true;
    } else {
      _showAddExpenseDialog();
    }
  }

  /// Saldo neto (una sola direccion) de un balance del API.
  double _netOf(Map<String, dynamic>? b) =>
      (((b?['theyOwe'] as num?) ?? 0) - ((b?['iOwe'] as num?) ?? 0))
          .abs()
          .toDouble();

  /// Guarda el neto anterior (para el conteo animado) y detecta gastos nuevos
  /// (para su entrada deslizada). La primera carga no anima.
  void _trackChanges(Map<String, dynamic>? newBalance, List<dynamic> newList) {
    _balanceFrom = _balance == null ? null : _netOf(_balance);
    final ids = <String>{
      for (final e in newList)
        if (e is Map && e['id'] != null) e['id'].toString(),
    };
    _newExpenseIds = _knownExpenseIds == null
        ? <String>{}
        : ids.difference(_knownExpenseIds!);
    _knownExpenseIds = ids;
  }

  Future<void> _silentReloadExpenses() async {
    try {
      final results = await Future.wait([
        familyService.fetchExpensesBalance(),
        familyService.fetchExpenses(),
      ]);
      if (!mounted) return;
      setState(() {
        final list = results[1] as List<dynamic>? ?? [];
        _trackChanges(results[0] as Map<String, dynamic>?, list);
        _balance = results[0] as Map<String, dynamic>?;
        _expenses = list;
      });
    } catch (_) {}
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
    });
    final results = await Future.wait([
      familyService.fetchExpensesBalance(),
      familyService.fetchExpenses(),
      familyService.fetchChildren(),
      familyService.fetchCustody(),
      familyService.fetchMembers(),
    ]);
    if (!mounted) return;
    _reloadDraft();
    final rawCustody = results[3] as Map<String, dynamic>?;
    final custody =
        (rawCustody?['arrangement'] as Map<String, dynamic>?) ?? rawCustody;
    final pctA =
        custody?['expenseSplitPctA'] ?? custody?['expense_split_pct_a'];
    final members = results[4] as List<Map<String, dynamic>>? ?? [];
    final otherName = otherParentFirstName(
      myUserId: familyService.currentUserId,
      members: members,
    );
    setState(() {
      final list = results[1] as List<dynamic>? ?? [];
      _trackChanges(results[0] as Map<String, dynamic>?, list);
      _balance = results[0] as Map<String, dynamic>?;
      _expenses = list;
      _children = results[2] as List<Map<String, dynamic>>? ?? [];
      _otherParentName = otherName;
      if (pctA != null) {
        _custodySplitPctA = (pctA as num).toInt();
      }
      _isLoading = false;
    });
    if (_pendingAdd) {
      _pendingAdd = false;
      _showAddExpenseDialog();
    }
  }

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _saveDraft(ExpenseDraft d) async {
    final familyId = familyService.familyId;
    if (familyId == null) return;
    await ExpenseDraftStore.save(familyId, d);
    if (mounted) setState(() => _draft = d.isEmpty ? null : d);
  }

  /// Gasto en vuelo (retraso de Deshacer o envio en curso).
  ExpenseDraft? _sendingDraft;

  Future<void> _showAddExpenseDialog({
    ExpenseDraft? from,
    bool suggestion = false,
  }) async {
    final resume = suggestion
        ? null
        : (from ?? (_sendingDraft == null ? _draft : null));
    final result = await Navigator.of(context).push<ExpenseFormResult>(
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(
          children: _children,
          defaultSplitPctA: _custodySplitPctA,
          resume: resume,
          suggestion: suggestion,
          onSaveDraft: _saveDraft,
        ),
      ),
    );
    if (result == null || !mounted) return;
    _scheduleExpenseSend(
      draft: result.draft,
      amount: result.amount,
      fileBytes: result.fileBytes,
      fileName: result.fileName,
      suggested: result.suggested,
    );
  }

  /// Guarda el borrador local y envia a la API tras 5 s; Deshacer cancela.
  void _scheduleExpenseSend({
    required ExpenseDraft draft,
    required double amount,
    Uint8List? fileBytes,
    String? fileName,
    bool suggested = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    _saveDraft(draft); // red de seguridad si se cierra la app
    _sendingDraft = draft;
    final demo = DemoMode.instance.active;
    // En demo el gasto se guarda al instante (balance, lista y totales se
    // recalculan juntos); Deshacer lo borra. Fuera de demo: 5 s de retraso.
    String? demoId;
    final send = DelayedSend(
      delay: demo ? Duration.zero : const Duration(seconds: 5),
      action: () async {
        await _sendExpense(
          draft,
          amount,
          fileBytes,
          fileName,
          messenger,
          suggested,
        );
        if (demo) {
          final list = DemoStore.instance.expenses;
          demoId = list.isEmpty ? null : list.last['id']?.toString();
        }
      },
    );
    messenger.clearSnackBars();
    showProgressToast(
      context,
      message: DemoMode.instance.active
          ? (suggested
                ? 'Sugerencia guardada en el demo.'
                : 'Gasto guardado en el demo.')
          : (suggested
                ? 'Sugerencia pendiente de envío. Se envía en 5 segundos.'
                : 'Gasto pendiente de envío. Se envía en 5 segundos.'),
      actionLabel: 'Deshacer',
      onAction: () async {
        if (demo && send.fired) {
          final id = demoId;
          if (id == null) return;
          await familyService.deleteExpense(id);
          HapticFeedback.selectionClick();
          if (mounted) _loadExpenses();
          showAppToastVia(messenger, 'Gasto cancelado en el demo.');
          return;
        }
        if (send.cancel()) {
          _sendingDraft = null;
          HapticFeedback.selectionClick();
          showAppToastVia(
            messenger,
            DemoMode.instance.active
                ? 'Gasto cancelado en el demo.'
                : 'Envío cancelado. Quedó como borrador.',
          );
        }
      },
    );
  }

  Future<void> _sendExpense(
    ExpenseDraft d,
    double amount,
    Uint8List? bytes,
    String? name,
    ScaffoldMessengerState messenger,
    bool suggested,
  ) async {
    String? fileId;
    if (bytes != null && name != null) {
      fileId = await familyService.uploadFamilyFile('receipts', bytes, name);
      if (fileId == null) {
        _sendingDraft = null;
        showAppToastVia(
          messenger,
          'No se pudo subir el recibo. El gasto quedó como borrador; puedes enviarlo de nuevo cuando tengas conexión.',
          duration: const Duration(seconds: 5),
        );
        return;
      }
    }
    final ok = await familyService.createExpense(
      childId: d.childId!,
      description: d.description.trim(),
      amountMXN: amount,
      evidenceFileId: fileId,
      splitPctA: d.splitPctA,
      category: d.category,
      dueDate: d.dueDate,
      purchaseDate: d.purchaseDate,
      notes: d.notes,
      isPrivate: d.isPrivate,
      suggested: suggested,
    );
    _sendingDraft = null;
    if (ok) {
      final isFirstExpense =
          !suggested &&
          await onboardingService.consumeFirstExpenseCelebration(
            familyId: familyService.familyId,
          );
      if (mounted) {
        showSuccessCheck(
          context,
          asset: kExpenseSuccessAnimation,
          label: isFirstExpense
              ? '¡Primer gasto registrado!'
              : (suggested ? 'Sugerencia enviada' : 'Gasto registrado'),
          badge: isFirstExpense ? 'Primera victoria' : null,
          subtitle: isFirstExpense
              ? 'Tu primer gasto compartido ya está en el balance.'
              : null,
        );
        if (isFirstExpense) _primeNotificationsSoon();
      }
      final familyId = familyService.familyId;
      if (familyId != null) {
        final stored = await ExpenseDraftStore.load(familyId);
        if (stored != null && stored.updatedAt == d.updatedAt) {
          await ExpenseDraftStore.clear(familyId);
        }
      }
      analyticsService.logExpenseCreated(amountMXN: amount);
      HapticFeedback.mediumImpact();
      // En demo ya hubo un toast propio («guardado en el demo»): no se
      // encola un segundo aviso generico.
      if (!DemoMode.instance.active) {
        showAppToastVia(
          messenger,
          suggested
              ? 'Compra sugerida. Le avisamos al otro padre o madre.'
              : d.isPrivate
              ? 'Gasto privado registrado. Solo tú lo ves.'
              : 'Gasto registrado. Ya aparece en el balance.',
        );
      }
      if (mounted) _loadExpenses();
      if (!d.isPrivate && !DemoMode.instance.active) {
        notificationService.showExpenseNotification(
          paidBy: 'Tú',
          description: d.description,
          amount: amount,
        );
      }
    } else {
      final limitReached = (familyService.lastExpenseError ?? '').contains(
        'free_expense_limit_reached',
      );
      showAppToastVia(
        messenger,
        limitReached
            ? 'Llegaste al límite de gastos del plan Gratis este mes. Con Esencial registras gastos sin límite y con 7 días de prueba.'
            : 'No se pudo enviar el gasto. Quedó como borrador; puedes enviarlo de nuevo.',
        duration: const Duration(seconds: 8),
        action: limitReached
            ? SnackBarAction(
                label: 'Ver planes',
                onPressed: () {
                  if (!mounted) return;
                  if (DemoMode.instance.gate('paywall')) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PaywallScreen()),
                  );
                },
              )
            : null,
      );
      if (mounted) setState(() {});
    }
  }

  void _showReportsDialog(BuildContext context) {
    // Demo: generar/exportar reporte es accion real; pide crear cuenta.
    if (DemoMode.instance.gate('report-expenses')) return;
    showDialog<void>(
      context: context,
      builder: (context) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: familyService.fetchExpensesReport(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AlertDialog(
                content: SizedBox(
                  height: 120,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Calculando 50/50 y generando reporte…'),
                      ],
                    ),
                  ),
                ),
              );
            }

            final report = snapshot.data;
            if (report == null) {
              return AlertDialog(
                title: const Text('Error'),
                content: const Text('No se pudo generar el reporte de gastos.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cerrar'),
                  ),
                ],
              );
            }

            final folio = report['reportFolio'] as String? ?? 'FOLIO-PENDIENTE';
            final summary = report['summary'] as Map<String, dynamic>? ?? {};
            final totalExpenses = (summary['totalExpenses'] as num? ?? 0)
                .toDouble();
            final totalSettled = (summary['totalSettled'] as num? ?? 0)
                .toDouble();
            final totalPending = (summary['totalPending'] as num? ?? 0)
                .toDouble();
            final expenses = report['expenses'] as List<dynamic>? ?? [];
            final rcs = Theme.of(context).colorScheme;
            final rdark = Theme.of(context).brightness == Brightness.dark;
            final rwarn = rdark
                ? rcs.tertiary
                : Color.lerp(rcs.tertiary, Colors.black, 0.4)!;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight.withValues(alpha: 0.1),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.fileText,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estado de Cuenta Familiar',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Documento de Apoyo y Transparencia',
                          style: TextStyle(
                            fontSize: 12,
                            color: rcs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: rdark
                              ? AppTheme.surfaceElevatedDark
                              : AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              PhosphorIconsRegular.fingerprint,
                              size: 18,
                              color: rcs.onSurface,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Folio: $folio',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: rcs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryLight.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Registrado',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: rcs.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    fmtMoney(totalExpenses, 2),
                                    textAlign: TextAlign.right,
                                    style: AppTypography.mono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppTypography.body16,
                                      color: rcs.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.secondaryLight.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Liquidado',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: rdark
                                          ? rcs.secondary
                                          : AppTheme.alertCoralTextLight,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    fmtMoney(totalSettled, 2),
                                    textAlign: TextAlign.right,
                                    style: AppTypography.mono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppTypography.body16,
                                      color: rdark
                                          ? rcs.secondary
                                          : AppTheme.alertCoralTextLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: totalPending > 0
                              ? rcs.tertiary.withValues(alpha: 0.14)
                              : (rdark
                                    ? AppTheme.surfaceElevatedDark
                                    : AppTheme.backgroundLight),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: totalPending > 0
                                ? rcs.tertiary.withValues(alpha: 0.35)
                                : rcs.outlineVariant,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              totalPending > 0
                                  ? 'Saldo pendiente total:'
                                  : 'Saldos al día:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: totalPending > 0
                                    ? rwarn
                                    : rcs.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${fmtMoney(totalPending, 2)} MXN',
                              textAlign: TextAlign.right,
                              style: AppTypography.mono(
                                fontSize: AppTypography.label14,
                                fontWeight: FontWeight.w700,
                                color: totalPending > 0
                                    ? rwarn
                                    : (rdark
                                          ? rcs.secondary
                                          : AppTheme.alertCoralTextLight),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Partidas de gasto registradas:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...expenses.map((e) {
                        final desc = e['description'] ?? 'Gasto';
                        final amt = (e['amountMXN'] as num? ?? 0).toDouble();
                        final status = e['status'] as String? ?? 'pending';
                        final isSettled = status == 'settled';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(
                                isSettled
                                    ? PhosphorIconsRegular.checkCircle
                                    : PhosphorIconsRegular.clock,
                                size: 16,
                                color: isSettled ? rcs.secondary : rcs.tertiary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  desc,
                                  style: TextStyle(
                                    fontSize: 12,
                                    decoration: isSettled
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              Text(
                                fmtMoney(amt, 2),
                                textAlign: TextAlign.right,
                                style: AppTypography.mono(
                                  fontSize: AppTypography.caption12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        report['legalNotice'] as String? ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: rcs.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                OutlinedButton.icon(
                  onPressed: () {
                    final clipboardText =
                        '''
==============================================
ESTADO DE CUENTA COPARENTING MX
Folio: $folio
Generado por: ${report['generatedBy']}
Fecha: ${DateTime.now().toLocal().toString().split('.')[0]}
----------------------------------------------
Total Registrado: ${fmtMoney(totalExpenses, 2)} MXN
Total Liquidado:  ${fmtMoney(totalSettled, 2)} MXN
Saldo Pendiente:  ${fmtMoney(totalPending, 2)} MXN
----------------------------------------------
Partidas:
${expenses.map((e) => "- ${e['description']}: ${fmtMoney((e['amountMXN'] as num? ?? 0), 2)} MXN [${e['status'] == 'settled' ? 'LIQUIDADO' : 'PENDIENTE'}]").join('\n')}
==============================================
${report['legalNotice']}
''';
                    Clipboard.setData(ClipboardData(text: clipboardText));
                    HapticFeedback.lightImpact();
                    showAppToast(context, 'Reporte copiado al portapapeles.');
                  },
                  icon: const Icon(PhosphorIconsRegular.copy, size: 16),
                  label: const Text('Copiar'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryLight,
                  ),
                  onPressed: () => _exportLegalReportDocument(context, report),
                  icon: const Icon(
                    PhosphorIconsRegular.downloadSimple,
                    size: 16,
                  ),
                  label: const Text('Compartir / Descargar'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _exportLegalReportDocument(
    BuildContext dialogCtx,
    Map<String, dynamic> report,
  ) async {
    if (DemoMode.instance.gate('export-expenses')) return;
    final expensesList = (report['expenses'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final summary = report['summary'] as Map<String, dynamic>? ?? {};
    final balanceMap = {'theyOwe': summary['totalPending'] ?? 0.0, 'iOwe': 0.0};
    final childName = expensesList.isNotEmpty
        ? (expensesList.first['childName'] ?? '')
        : '';

    AppHaptics.selection();
    if (mounted) {
      Navigator.pop(dialogCtx);
    }

    if (!mounted) return;

    showModalBottomSheet(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r32),
        ),
      ),
      builder: (sheetCtx) {
        final sheetTheme = Theme.of(sheetCtx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSheetDark
                            ? AppTheme.primaryLight.withValues(alpha: 0.4)
                            : AppTheme.primaryLight.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        PhosphorIconsRegular.fileText,
                        color: isSheetDark
                            ? AppTheme.primaryDark
                            : AppTheme.primaryLight,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reporte de Gastos Familiar',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: sheetTheme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            'Documento informativo de apoyo y transparencia',
                            style: TextStyle(
                              fontSize: 12,
                              color: isSheetDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? AppTheme.primaryLight.withValues(alpha: 0.4)
                        : AppTheme.primaryLight.withValues(alpha: 0.12),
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
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Guarda el archivo PDF directamente en tu carpeta de Descargas',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  trailing: Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 14,
                    color: AppTheme.onSurfaceVariantLight,
                  ),
                  onTap: () async {
                    AppHaptics.selection();
                    Navigator.pop(sheetCtx);
                    final stepMessenger = ScaffoldMessenger.of(context);
                    showAppToastVia(
                      stepMessenger,
                      'Generando PDF…',
                      duration: const Duration(seconds: 2),
                    );
                    try {
                      final path = await pdfReportService
                          .downloadExpensesReportToDevice(
                            familyName:
                                await familyService.fetchFamilyName() ??
                                'Familia CoParenting',
                            expenses: expensesList,
                            balance: balanceMap,
                            childName: childName,
                          );
                      if (path != null) {
                        stepMessenger.hideCurrentSnackBar();
                        showAppToastVia(
                          stepMessenger,
                          'Verificando archivo…',
                          duration: const Duration(seconds: 1),
                        );
                        final f = File(path);
                        if (!await f.exists() || await f.length() == 0) {
                          throw Exception(
                            'el archivo no se guardo correctamente',
                          );
                        }
                      }
                      AppHaptics.success();
                      if (mounted && path != null) {
                        showAppToast(
                          context,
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
                        showAppToast(
                          context,
                          'No se pudo guardar el reporte. Inténtalo de nuevo en unos minutos.',
                          duration: const Duration(seconds: 5),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.whatsappGreen,
                    child: SvgPicture.asset(
                      'assets/images/whatsapp_logo.svg',
                      width: 20,
                      height: 20,
                    ),
                  ),
                  title: Text(
                    'WhatsApp / Mensaje de apoyo familiar',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Mensaje cordial pre-redactado + PDF informativo adjunto',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  trailing: Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 14,
                    color: AppTheme.onSurfaceVariantLight,
                  ),
                  onTap: () async {
                    AppHaptics.success();
                    Navigator.pop(sheetCtx);
                    final stepMessenger = ScaffoldMessenger.of(context);
                    showAppToastVia(
                      stepMessenger,
                      'Generando PDF…',
                      duration: const Duration(seconds: 2),
                    );
                    try {
                      await pdfReportService.generateAndShareWithFormalMessage(
                        familyName:
                            await familyService.fetchFamilyName() ??
                            'Familia CoParenting',
                        expenses: expensesList,
                        balance: balanceMap,
                        childName: childName,
                      );
                      stepMessenger.hideCurrentSnackBar();
                      showAppToastVia(
                        stepMessenger,
                        'Verificando archivo…',
                        duration: const Duration(seconds: 1),
                      );
                    } catch (e) {
                      stepMessenger.hideCurrentSnackBar();
                      if (mounted) {
                        showAppToast(
                          context,
                          'No se pudo compartir el reporte. Inténtalo de nuevo en unos minutos.',
                          duration: const Duration(seconds: 5),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? AppTheme.surfaceDark
                        : AppTheme.backgroundLight,
                    child: Icon(
                      PhosphorIconsRegular.printer,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  title: Text(
                    'Compartir PDF / Imprimir',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Abre el diálogo nativo para compartir en Drive, correo o imprimir',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  trailing: Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 14,
                    color: AppTheme.onSurfaceVariantLight,
                  ),
                  onTap: () async {
                    AppHaptics.selection();
                    Navigator.pop(sheetCtx);
                    final stepMessenger = ScaffoldMessenger.of(context);
                    showAppToastVia(
                      stepMessenger,
                      'Generando PDF…',
                      duration: const Duration(seconds: 2),
                    );
                    try {
                      await pdfReportService.generateAndShareExpensesReport(
                        familyName:
                            await familyService.fetchFamilyName() ??
                            'Familia CoParenting',
                        expenses: expensesList,
                        balance: balanceMap,
                        childName: childName,
                      );
                      stepMessenger.hideCurrentSnackBar();
                      showAppToastVia(
                        stepMessenger,
                        'Verificando archivo…',
                        duration: const Duration(seconds: 1),
                      );
                    } catch (e) {
                      stepMessenger.hideCurrentSnackBar();
                      if (mounted) {
                        showAppToast(
                          context,
                          'No se pudo preparar el PDF. Inténtalo de nuevo en unos minutos.',
                          duration: const Duration(seconds: 5),
                        );
                      }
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

  void _showSettleDialog({String? expenseId, double? amount}) {
    // Demo: no se liquida ni se simula un pago.
    if (DemoMode.instance.gate('settle-expense')) return;
    final notesController = TextEditingController(text: 'Transferencia SPEI');
    String? selectedFileName;
    Uint8List? selectedFileBytes;

    final isSingle = expenseId != null;
    final titleText = isSingle ? 'Liquidar Gasto' : 'Saldar Deuda Total';
    final amountText = amount != null ? '${fmtMoney(amount, 2)} MXN' : '';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            Future<void> pickEvidenceImage(ImageSource source) async {
              final picker = ImagePicker();
              final picked = await picker.pickImage(
                source: source,
                imageQuality: 85,
                maxWidth: 1920,
                maxHeight: 1920,
              );
              if (picked != null) {
                final bytes = await picked.readAsBytes();
                setStateDialog(() {
                  selectedFileName = picked.name;
                  selectedFileBytes = bytes;
                });
              }
            }

            Future<void> pickEvidenceFile() async {
              final result = await FilePicker.pickFile(
                type: FileType.custom,
                allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
              );
              if (result != null) {
                final file = result;
                Uint8List? bytes;
                if (file.path != null) {
                  bytes = await XFile(file.path!).readAsBytes();
                }
                if (bytes != null) {
                  setStateDialog(() {
                    selectedFileName = file.name;
                    selectedFileBytes = bytes;
                  });
                }
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryLight.withValues(alpha: 0.1),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.money,
                      color: AppTheme.secondaryLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titleText,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (amountText.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              (Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.surfaceElevatedDark
                              : AppTheme.backgroundLight),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Monto a saldar:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              amountText,
                              style: AppTypography.mono(
                                fontSize: AppTypography.title22,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Concepto / Referencia',
                        hintText: 'Ej. Transferencia SPEI BBVA #1234',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Comprobante de pago (Opcional):',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryLight.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              PhosphorIconsRegular.checkCircle,
                              color: AppTheme.secondaryLight,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                selectedFileName!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Theme.of(context).colorScheme.secondary
                                      : AppTheme.alertCoralTextLight,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                PhosphorIconsRegular.x,
                                size: 18,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              tooltip: 'Quitar archivo adjunto',
                              onPressed: () {
                                setStateDialog(() {
                                  selectedFileName = null;
                                  selectedFileBytes = null;
                                });
                              },
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  pickEvidenceImage(ImageSource.camera),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.surfaceElevatedDark
                                      : AppTheme.backgroundLight),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.camera,
                                      size: 20,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Cámara',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  pickEvidenceImage(ImageSource.gallery),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.surfaceElevatedDark
                                      : AppTheme.backgroundLight),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.image,
                                      size: 20,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Galería',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: pickEvidenceFile,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.surfaceElevatedDark
                                      : AppTheme.backgroundLight),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.paperclip,
                                      size: 20,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Archivo',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.secondaryDark
                        : AppTheme.secondaryLight,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setStateDialog(() => isSubmitting = true);
                          String? uploadedEvidenceId;
                          if (selectedFileBytes != null &&
                              selectedFileName != null) {
                            uploadedEvidenceId = await familyService
                                .uploadFamilyFile(
                                  'receipts',
                                  selectedFileBytes!,
                                  selectedFileName!,
                                );
                          }

                          final notes = notesController.text.trim();
                          bool success = false;
                          if (isSingle) {
                            success = await familyService.settleExpense(
                              expenseId,
                              settlementEvidenceFileId: uploadedEvidenceId,
                              settlementNotes: notes,
                            );
                          } else {
                            success = await familyService.settleAllExpenses(
                              settlementEvidenceFileId: uploadedEvidenceId,
                              settlementNotes: notes,
                            );
                          }

                          setStateDialog(() => isSubmitting = false);
                          if (context.mounted) Navigator.pop(context);

                          if (success) {
                            if (mounted) {
                              showSuccessCheck(
                                this.context,
                                asset: kSettleSuccessAnimation,
                                label: 'Liquidación registrada',
                              );
                            }
                            analyticsService.logExpenseSettled(amountMXN: 0);
                            playServices.recordMilestoneAndRequestReview(
                              'expense_settled',
                            );
                            HapticFeedback.mediumImpact();
                            notificationService.showNotification(
                              title: 'Liquidación registrada',
                              body:
                                  'Se ha registrado la liquidación de gastos exitosamente.',
                              payload: 'expenses',
                            );
                            if (context.mounted) {
                              showAppToast(context, 'Liquidación registrada.');
                            }
                            _loadExpenses();
                          } else {
                            if (context.mounted) {
                              showAppToast(
                                context,
                                'No se pudo registrar la liquidación. Revisa tu conexión e inténtalo de nuevo.',
                                duration: const Duration(seconds: 5),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text('Calculando 50/50…'),
                          ],
                        )
                      : const Text('Confirmar Pago'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myUserId = authService.currentUser?.id;

    final iOwe = _balance?['iOwe'] as num? ?? 0.0;
    final theyOwe = _balance?['theyOwe'] as num? ?? 0.0;
    final balanceStyle = AppTypography.mono(
      fontSize: AppTypography.display44,
      fontWeight: FontWeight.w700,
      height: 1.0,
      color: (theyOwe - iOwe).abs() < 0.01
          ? (Theme.of(context).brightness == Brightness.dark
                ? AppTheme.onSurfaceDark
                : AppTheme.onSurfaceLight)
          : (theyOwe >= iOwe
                ? (Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.secondaryDark
                      : AppTheme.secondaryLight)
                : (Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.tertiaryDark
                      : AppTheme.warningTextLight)),
    );

    final isDark = theme.brightness == Brightness.dark;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return AppTabs(
      length: 3,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          title: Row(
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 28,
                height: 28,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 8),
              Text(
                'Gastos',
                style: AppTypography.display(
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(
                PhosphorIconsRegular.arrowClockwise,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
              tooltip: 'Actualizar',
              onPressed: _loadExpenses,
            ),
            IconButton(
              icon: Icon(
                _isBalanceVisible
                    ? PhosphorIconsRegular.eye
                    : PhosphorIconsRegular.eyeSlash,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
              tooltip: _isBalanceVisible ? 'Ocultar saldos' : 'Mostrar saldos',
              onPressed: () {
                setState(() {
                  _isBalanceVisible = !_isBalanceVisible;
                });
              },
            ),
            IconButton(
              icon: Icon(
                PhosphorIconsRegular.bell,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
              tooltip: 'Centro de actividad',
              onPressed: () => openActivityCenter(context),
            ),
          ],
          bottom: const TabBar(
            labelPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s4),
            tabs: [
              Tab(
                child: FittedBox(fit: BoxFit.scaleDown, child: Text('Resumen')),
              ),
              Tab(
                child: FittedBox(fit: BoxFit.scaleDown, child: Text('Lista')),
              ),
              Tab(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Liquidaciones'),
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const ShimmerList(count: 4)
            : (familyService.failedFetches.contains('expenses') &&
                  _expenses.isEmpty)
            ? ErrorRetryCard(onRetry: _loadExpenses)
            : AppTabView(
                children: [
                  _tabScroll('gastos-resumen', bottomInset, [
                    Container(
                      margin: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        AppSpacing.s8,
                        AppSpacing.s16,
                        0,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s24,
                        vertical: AppSpacing.s16,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.surfaceDark
                            : AppTheme.surfaceLight,
                        borderRadius: AppRadius.br24,
                        border: Border.all(
                          color: isDark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Builder(
                            builder: (ctx) {
                              final bigText =
                                  MediaQuery.textScalerOf(ctx).scale(1.0) >
                                  1.15;
                              final palette = AppTheme.of(ctx);
                              final net = theyOwe - iOwe;
                              final isEven = net.abs() < 0.01;
                              final inFavor = net > 0;
                              final pillLabel = isEven
                                  ? 'Al corriente'
                                  : (inFavor
                                        ? 'Saldo a tu favor'
                                        : 'Por liquidar');
                              final pillBg = isEven
                                  ? palette.surfaceMuted
                                  : (inFavor
                                        ? palette.primarySoft
                                        : palette.coralSoft);
                              final pillFg = isEven
                                  ? palette.onSurfaceVariant
                                  : (inFavor
                                        ? palette.primary
                                        : (Theme.of(ctx).brightness ==
                                                  Brightness.dark
                                              ? palette.coral
                                              : AppTheme.alertCoralTextLight));
                              final statusColumn = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: AppSpacing.s8,
                                    runSpacing: AppSpacing.s4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'ESTADO DE CUENTA',
                                        style: AppTypography.sans(
                                          fontSize: AppTypography.caption12,
                                          color: palette.onSurfaceVariant,
                                          letterSpacing: 1.2,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.s8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: pillBg,
                                          borderRadius: AppRadius.br12,
                                        ),
                                        child: Text(
                                          pillLabel,
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.caption12,
                                            fontWeight: FontWeight.w700,
                                            color: pillFg,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  AppSpacing.v8,
                                  Text(
                                    isEven
                                        ? 'Estás al corriente'
                                        : (inFavor
                                              ? (_otherParentName != null
                                                    ? 'Balance del mes: $_otherParentName te debe'
                                                    : 'Balance del mes: te deben')
                                              : (_otherParentName != null
                                                    ? 'Balance del mes: le debes a $_otherParentName'
                                                    : 'Balance del mes: tú debes')),
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.label14,
                                      fontWeight: FontWeight.w600,
                                      color: palette.onSurface,
                                    ),
                                  ),
                                ],
                              );
                              const art = AppIllustration(
                                AppIllustrations.customSplitExpenses,
                                height: 76,
                                width: 120,
                              );
                              if (bigText) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Center(child: art),
                                    AppSpacing.v8,
                                    statusColumn,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(child: statusColumn),
                                  AppSpacing.h8,
                                  art,
                                ],
                              );
                            },
                          ),
                          AppSpacing.v4,
                          Row(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: _isBalanceVisible
                                      ? AnimatedCounter(
                                          key: const ValueKey(
                                            'balance_counter',
                                          ),
                                          value: (theyOwe - iOwe)
                                              .abs()
                                              .toDouble(),
                                          from: _balanceFrom,
                                          format: (v) => fmtMoney(v, 0),
                                          textAlign: TextAlign.left,
                                          style: balanceStyle,
                                        )
                                      : Text(
                                          '***',
                                          textAlign: TextAlign.left,
                                          style: balanceStyle,
                                        ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.v4,
                          Text(
                            'MXN · lo que te deben menos lo que debes',
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: isDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                            ),
                          ),
                          AppSpacing.v12,
                          // Una sola direccion neta: si un lado es $0 no se
                          // muestra (evita "te debe $0.00" junto a "le debes").
                          Row(
                            key: const Key('expenses_balance_cards'),
                            children: [
                              if (theyOwe >= 0.005 || iOwe < 0.005)
                                Expanded(
                                  child: _buildBalanceCard(
                                    context,
                                    _otherParentName != null
                                        ? '$_otherParentName te debe'
                                        : 'Te deben',
                                    _isBalanceVisible
                                        ? fmtMoney(theyOwe, 2)
                                        : '***',
                                    isDark
                                        ? AppTheme.secondaryDark
                                        : AppTheme.secondaryLight,
                                    PhosphorIconsRegular.arrowDown,
                                  ),
                                ),
                              if (theyOwe >= 0.005 && iOwe >= 0.005)
                                AppSpacing.h12,
                              if (iOwe >= 0.005)
                                Expanded(
                                  child: _buildBalanceCard(
                                    context,
                                    _otherParentName != null
                                        ? 'Le debes a $_otherParentName'
                                        : 'Tú debes',
                                    _isBalanceVisible
                                        ? fmtMoney(iOwe, 2)
                                        : '***',
                                    isDark
                                        ? AppTheme.coralDark
                                        : AppTheme.alertCoralTextLight,
                                    PhosphorIconsRegular.arrowUp,
                                  ),
                                ),
                            ],
                          ),
                          AppSpacing.v12,
                          if (iOwe > 0) ...[
                            _buildSettleButton(iOwe, isDark),
                            AppSpacing.v12,
                          ],
                          ExpenseStateSummaryRow(
                            summary: summarizeExpenseStates(
                              _expenses,
                              myUserId: myUserId,
                              now: DateTime.now(),
                            ),
                            hideAmounts: !_isBalanceVisible,
                          ),
                          AppSegmentedTabs<ExpenseView>(
                            values: ExpenseView.values,
                            value: _view,
                            labelOf: (v) => v == ExpenseView.balance
                                ? 'Balance'
                                : 'Por categoría',
                            onChanged: (v) => setState(() => _view = v),
                          ),
                          // Dona de reparto por quien pago / por categoria
                          Builder(
                            builder: (context) {
                              double totalMine = 0;
                              double totalOther = 0;
                              for (final e in _expenses) {
                                if (!expenseCounts(e as Map)) continue;
                                final isM =
                                    (e['paidByUserId'] ??
                                        e['paid_by_user_id']) ==
                                    myUserId;
                                final a =
                                    double.tryParse(
                                      (e['amountMXN'] ?? e['amount_mxn'] ?? '0')
                                          .toString(),
                                    ) ??
                                    0.0;
                                if (isM) {
                                  totalMine += a;
                                } else {
                                  totalOther += a;
                                }
                              }
                              final totalSpent = totalMine + totalOther;
                              if (totalSpent <= 0) {
                                return const SizedBox.shrink();
                              }
                              final pctM = ((totalMine / totalSpent) * 100)
                                  .round();
                              final otherLabel =
                                  _otherParentName ?? 'Otro padre/madre';
                              final palette = AppTheme.of(context);
                              final pctO = 100 - pctM;
                              return Container(
                                margin: const EdgeInsets.only(
                                  top: AppSpacing.s12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _view == ExpenseView.balance
                                          ? 'Reparto: aporte total ${fmtMoney(totalSpent, 0)}'
                                          : 'Gasto por categoría: ${fmtMoney(totalSpent, 0)}',
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w600,
                                        color: palette.onSurfaceVariant,
                                      ),
                                    ),
                                    if (_view == ExpenseView.balance) ...[
                                      AppSpacing.v8,
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              'Tú $pctM%',
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.sans(
                                                fontSize:
                                                    AppTypography.caption12,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                            ),
                                          ),
                                          AppSpacing.h8,
                                          Flexible(
                                            child: Text(
                                              '$otherLabel $pctO%',
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.sans(
                                                fontSize:
                                                    AppTypography.caption12,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? palette.secondary
                                                    : AppTheme
                                                          .alertCoralTextLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      AppSpacing.v4,
                                      Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          ClipRRect(
                                            borderRadius: AppRadius.br12,
                                            child: SizedBox(
                                              height: 8,
                                              child: Row(
                                                children: [
                                                  if (pctM > 0)
                                                    Expanded(
                                                      flex: pctM,
                                                      child: Container(
                                                        color: theme
                                                            .colorScheme
                                                            .primary,
                                                      ),
                                                    ),
                                                  if (pctO > 0)
                                                    Expanded(
                                                      flex: pctO,
                                                      child: Container(
                                                        color:
                                                            palette.secondary,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 2,
                                            height: 12,
                                            color: palette.onSurface.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    AppSpacing.v8,
                                    if (_view == ExpenseView.category)
                                      _buildCategoryDonut(),
                                  ],
                                ),
                              );
                            },
                          ),
                          AppSpacing.v12,
                          ExpenseChart(expenses: _expenses, myUserId: myUserId),
                          AppSpacing.v12,
                          Row(
                            children: [
                              Expanded(
                                child: iOwe > 0
                                    ? OutlinedButton(
                                        onPressed: () =>
                                            _showReportsDialog(context),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: theme
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.08),
                                          side: BorderSide(
                                            color: theme.colorScheme.primary
                                                .withValues(alpha: 0.28),
                                          ),
                                          foregroundColor:
                                              theme.colorScheme.primary,
                                          minimumSize: const Size(44, 48),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: AppRadius.br16,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppSpacing.s12,
                                          ),
                                        ),
                                        child: Text(
                                          'Ver Reportes',
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.label14,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      )
                                    : ElevatedButton(
                                        onPressed: () =>
                                            _showReportsDialog(context),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              theme.colorScheme.primary,
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(44, 48),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: AppRadius.br16,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppSpacing.s12,
                                          ),
                                          elevation: 0,
                                        ),
                                        child: Text(
                                          'Ver Reportes',
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.label14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ]),
                  _tabScroll('gastos-lista', bottomInset, [
                    if (_children.length > 1)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s16,
                          AppSpacing.s8,
                          AppSpacing.s16,
                          0,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ChildFilterBar(
                            children: _children,
                            selectedChildId: _selectedChildId,
                            onSelected: (id) =>
                                setState(() => _selectedChildId = id),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton.icon(
                              key: const Key('expenses-add-cta'),
                              onPressed: _showAddExpenseDialog,
                              icon: const Icon(PhosphorIconsBold.plus),
                              label: Text(
                                'Agregar gasto',
                                style: AppTypography.sans(
                                  fontSize: AppTypography.body16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.onColor(
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.accentDark
                                        : AppTheme.accentLight,
                                  ),
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? AppTheme.accentDark
                                    : AppTheme.accentLight,
                                foregroundColor: AppTheme.onColor(
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.accentDark
                                      : AppTheme.accentLight,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.br16,
                                ),
                              ),
                            ),
                          ),
                          AppSpacing.v4,
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _showAddExpenseDialog(suggestion: true),
                                child: const Text('Sugerir compra'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  final target =
                                      await pickExpenseWithoutReceipt(
                                        context,
                                        _expenses,
                                        myUserId,
                                      );
                                  if (target == null || !context.mounted) {
                                    return;
                                  }
                                  if (await attachReceiptToExpense(
                                    context,
                                    target,
                                  )) {
                                    _loadExpenses();
                                  }
                                },
                                child: const Text('Subir comprobante'),
                              ),
                              TextButton(
                                onPressed: () {
                                  if (iOwe > 0) {
                                    _showSettleDialog(amount: iOwe.toDouble());
                                  } else {
                                    showAppToast(
                                      context,
                                      'No tienes saldo por liquidar.',
                                    );
                                  }
                                },
                                child: const Text('Liquidar'),
                              ),
                            ],
                          ),
                          AppSpacing.v8,
                          FilterChipsBar<ExpenseStatusFilter>(
                            options: ExpenseStatusFilter.values,
                            selected: _statusFilter,
                            labelOf: (f) => switch (f) {
                              ExpenseStatusFilter.paid => 'Pagado',
                              ExpenseStatusFilter.pending => 'Pendiente',
                              ExpenseStatusFilter.overdue => 'Vencido',
                              ExpenseStatusFilter.draft => 'Borrador',
                            },
                            onChanged: (f) => setState(() => _statusFilter = f),
                            shown: _shownCount,
                            total: _totalCount,
                          ),
                          AppSpacing.v8,
                          if (_showDraftInList) _buildDraftItem(context),
                          if (CoachMarks.reportEmpty(
                            CoachMarks.expenses,
                            _expenses.isEmpty && _draft == null,
                          ))
                            AppEmptyState(
                              icon: PhosphorIconsRegular.receipt,
                              illustration: AppIllustrations.expenses,
                              title: 'Aún no hay gastos',
                              message:
                                  'Registren juntos lo que necesita su hijo/a y el reparto queda claro para ambos.',
                              actionLabel: 'Agrega tu primer gasto',
                              onAction: _showAddExpenseDialog,
                              secondaryAction: true,
                            )
                          else if (_visibleExpenses.isEmpty &&
                              !_showDraftInList)
                            AppEmptyState(
                              icon: PhosphorIconsRegular.funnelSimpleX,
                              illustration: AppIllustrations.search,
                              title: 'Sin gastos con este filtro',
                              message:
                                  'Cambia o limpia los filtros para ver el resto.',
                              actionLabel: 'Limpiar filtros',
                              secondaryAction: true,
                              onAction: () => setState(() {
                                _tab = ExpenseTab.all;
                                _statusFilter = null;
                              }),
                            ),
                          ..._visibleExpenses.map(
                            (e) => _expenseTile(context, e, myUserId),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  _tabScroll(
                    'gastos-liquidaciones',
                    bottomInset,
                    _buildSettlements(context, iOwe, myUserId),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _tabScroll(String key, double bottomInset, List<Widget> children) {
    return RefreshIndicator(
      onRefresh: _loadExpenses,
      child: SingleChildScrollView(
        key: PageStorageKey<String>(key),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: staggerAll([
            ...children,
            SizedBox(height: bottomInset > 0 ? bottomInset + 144 : 144),
          ]),
        ),
      ),
    );
  }

  Widget _buildSettleButton(num iOwe, bool isDark) {
    final fgColor = AppTheme.onColor(
      isDark ? AppTheme.accentDark : AppTheme.accentLight,
    );
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _showSettleDialog(amount: iOwe.toDouble()),
        icon: AppCustomIcon(
          AppCustomIconId.liquidacion,
          size: 20,
          color: fgColor,
        ),
        label: Text(
          DemoMode.instance.active
              ? 'Saldar (requiere cuenta)'
              : 'Saldar ${fmtMoney(iOwe, 2)} MXN vía SPEI / CoDi',
          style: AppTypography.display(
            fontWeight: FontWeight.w700,
            fontSize: AppTypography.label14,
            color: fgColor,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? AppTheme.accentDark : AppTheme.accentLight,
          foregroundColor: AppTheme.onColor(
            isDark ? AppTheme.accentDark : AppTheme.accentLight,
          ),
          minimumSize: const Size(44, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        ),
      ),
    );
  }

  List<Widget> _buildSettlements(
    BuildContext context,
    num iOwe,
    String? myUserId,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final settled = _expenses
        .where((e) => !expenseIsPrivate(e as Map) && _isSettledExpense(e))
        .toList();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s16,
          AppSpacing.s16,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                borderRadius: AppRadius.br24,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: Column(
                children: [
                  const AppIllustration(
                    AppIllustrations.customSettlement,
                    height: 108,
                  ),
                  AppSpacing.v8,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppCustomIcon(
                        AppCustomIconId.liquidacion,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      AppSpacing.h8,
                      Flexible(
                        child: Text(
                          iOwe > 0
                              ? 'Salda en paz y conserva tu comprobante'
                              : 'Cuentas claras y en calma',
                          textAlign: TextAlign.center,
                          style: AppTypography.sans(
                            fontSize: AppTypography.label14,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppSpacing.v12,
            _buildBalanceCard(
              context,
              'Por liquidar',
              _isBalanceVisible ? fmtMoney(iOwe, 2) : '***',
              isDark ? AppTheme.coralDark : AppTheme.alertCoralTextLight,
              PhosphorIconsRegular.arrowUp,
            ),
            AppSpacing.v12,
            if (iOwe > 0)
              _buildSettleButton(iOwe, isDark)
            else
              Text(
                'No tienes saldo por liquidar.',
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            AppSpacing.v24,
            if (settled.isEmpty)
              AppEmptyState(
                icon: PhosphorIconsRegular.handshake,
                illustration: AppIllustrations.settlements,
                title: 'Aún no hay liquidaciones',
                message: 'Los gastos saldados aparecerán aquí.',
                actionLabel: 'Actualizar',
                onAction: _loadExpenses,
                secondaryAction: true,
              )
            else ...[
              Text(
                'Gastos liquidados',
                style: AppTypography.display(
                  fontSize: AppTypography.body16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              AppSpacing.v12,
              ...settled.map((e) => _expenseTile(context, e, myUserId)),
            ],
          ],
        ),
      ),
    ];
  }

  IconData _categoryIcon(String key) => switch (key) {
    'colegiatura' => PhosphorIconsRegular.graduationCap,
    'salud' => PhosphorIconsRegular.heartbeat,
    'alimentacion' => PhosphorIconsRegular.forkKnife,
    'ropa' => PhosphorIconsRegular.tShirt,
    'transporte' => PhosphorIconsRegular.car,
    'actividades' => PhosphorIconsRegular.soccerBall,
    _ => PhosphorIconsRegular.receipt,
  };

  Widget _expenseTile(BuildContext context, dynamic expense, String? myUserId) {
    final theme = Theme.of(context);
    final isMine =
        (expense['paidByUserId'] ?? expense['paid_by_user_id']) == myUserId;
    final amount =
        double.tryParse(
          (expense['amountMXN'] ?? expense['amount_mxn'] ?? '0').toString(),
        ) ??
        0.0;
    final catKey = expenseCategoryKey(expense as Map);
    final otherLabel = _otherParentName ?? 'Otro';
    final tile = _buildExpenseItem(
      context,
      expense: expense as Map<String, dynamic>,
      title: expense['description'] ?? 'Gasto',
      subtitle: isMine ? 'Tú pagaste' : '$otherLabel pagó',
      amount: fmtMoney(amount, 2),
      icon: _categoryIcon(catKey),
      color: isMine ? theme.colorScheme.primary : theme.colorScheme.secondary,
      evidenceFileName:
          expense['evidenceFileName'] ??
          expense['evidence_file_name'] ??
          expense['description'] ??
          'comprobante',
      evidenceFileId: expense['evidenceFileId'] ?? expense['evidence_file_id'],
    );
    final id = expense['id']?.toString();
    if (id != null && _newExpenseIds.contains(id)) {
      return SlideInEntry(key: ValueKey('expense_new_$id'), child: tile);
    }
    return tile;
  }

  Widget _buildCategoryDonut() {
    final totals = <String, double>{};
    for (final e in _expenses) {
      if (!expenseCounts(e as Map)) continue;
      final k = expenseCategoryKey(e);
      totals[k] = (totals[k] ?? 0) + expenseAmount(e);
    }
    final segments = <DonutSegment>[];
    for (var i = 0; i < kExpenseCategories.length; i++) {
      final c = kExpenseCategories[i];
      final v = totals[c.key] ?? 0;
      if (v > 0) {
        segments.add(
          DonutSegment(
            c.label,
            v,
            AppTheme.categoryPalette[i % AppTheme.categoryPalette.length],
          ),
        );
      }
    }
    segments.sort((a, b) => b.value.compareTo(a.value));
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    final top = segments.isEmpty
        ? 0
        : (segments.first.value / total * 100).round();
    return SplitDonut(centerLabel: '$top%', segments: segments);
  }

  Widget _buildDraftItem(BuildContext context) {
    final d = _draft!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final amount = parseMoneyInput(d.amountText).value;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: InkWell(
        borderRadius: AppRadius.br24,
        onTap: () {
          if (_sendingDraft != null) {
            showAppToast(context, 'Este gasto se está enviando.');
            return;
          }
          _showAddExpenseDialog(from: d);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.description.trim().isEmpty
                          ? 'Gasto sin descripción'
                          : d.description.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      'Sin enviar · ${expenseCategoryLabel(d.category)}',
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
              AppSpacing.h8,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount == null ? '-' : fmtMoney(amount, 2),
                    style: AppTypography.mono(
                      fontWeight: FontWeight.bold,
                      fontSize: AppTypography.body16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  AppSpacing.v4,
                  const StatusBadge(label: 'Borrador', tone: BadgeTone.neutral),
                ],
              ),
              IconButton(
                tooltip: 'Descartar borrador',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(PhosphorIconsRegular.trash),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Descartar borrador'),
                      content: const Text(
                        'Se borra este gasto sin enviar. No afecta el libro compartido.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Cancelar'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Descartar'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await _saveDraft(
                      ExpenseDraft(
                        description: '',
                        amountText: '',
                        childId: null,
                        splitPctA: 50,
                        category: 'otros',
                        dueDate: null,
                        updatedAt: DateTime.now(),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(
    BuildContext context,
    String title,
    String amount,
    Color amountColor,
    IconData trendIcon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(trendIcon, size: 16, color: amountColor),
              AppSpacing.h4,
              Text(
                title,
                style: AppTypography.sans(
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                  fontWeight: FontWeight.w400,
                  fontSize: AppTypography.caption12,
                ),
              ),
            ],
          ),
          AppSpacing.v8,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              textAlign: TextAlign.right,
              style: AppTypography.mono(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _itemSubtitleLine(Map<dynamic, dynamic> e, String who) {
    final cat = expenseCategoryLabel(expenseCategoryKey(e));
    final due = expenseDueDate(e);
    final dueText = (due != null && !isExpenseSettled(e))
        ? ' · Vence ${due.day.toString().padLeft(2, '0')}/${due.month.toString().padLeft(2, '0')}'
        : '';
    return '$who · $cat$dueText';
  }

  Widget _buildExpenseItem(
    BuildContext context, {
    required Map<String, dynamic> expense,
    required String title,
    required String subtitle,
    required String amount,
    required IconData icon,
    required Color color,
    String? evidenceFileId,
    String? evidenceFileName,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final bool isMine = subtitle.startsWith('Tú');
    final String rawStatus = (expense['status'] as String? ?? 'pending')
        .toLowerCase();
    final bool isSettled = rawStatus == 'settled';
    final int splitPct = expenseSplitPctA(expense);
    final bool hasReceipt = evidenceFileId != null;

    final String statusLabel = isSettled
        ? 'Liquidado'
        : (isMine ? 'Tú pagaste' : 'Pendiente');

    final Color statusColor = isSettled
        ? palette.secondary
        : (isMine ? palette.primary : palette.amber);

    final Color statusBg = isSettled
        ? palette.secondary.withValues(alpha: isDark ? 0.22 : 0.14)
        : (isMine ? palette.primarySoft : palette.amberSoft);

    return Padding(
      key: ValueKey('expense-${expense['id']}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: OpenContainer<void>(
        transitionDuration: AppMotion.reduced(context)
            ? Duration.zero
            : kHeroDuration,
        closedElevation: 0,
        openElevation: 0,
        closedColor: Colors.transparent,
        middleColor: theme.scaffoldBackgroundColor,
        openColor: theme.scaffoldBackgroundColor,
        closedShape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
        tappable: false,
        openBuilder: (_, close) => NestedHeroNavigator(
          builder: (c) => _buildExpenseDetail(
            c,
            close,
            expense: expense,
            title: title,
            subtitle: subtitle,
            amount: amount,
            statusLabel: statusLabel,
            statusColor: statusColor,
            statusBg: statusBg,
            isSettled: isSettled,
            isMine: isMine,
            evidenceFileId: evidenceFileId,
            evidenceFileName: evidenceFileName,
          ),
        ),
        closedBuilder: (cardCtx, openDetail) => Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: isDark ? AppTheme.surfaceDark : palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.br24,
            side: BorderSide(
              color: isSettled
                  ? palette.secondary.withValues(alpha: isDark ? 0.45 : 0.22)
                  : palette.outline,
            ),
          ),
          child: InkWell(
            borderRadius: AppRadius.br24,
            onTap: () => _openExpenseSheet(
              cardCtx,
              expense: expense,
              title: title,
              subtitle: subtitle,
              amount: amount,
              isMine: isMine,
              hasReceipt: hasReceipt,
              openDetail: openDetail,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: (isSettled ? palette.secondary : color).withValues(
                        alpha: isDark ? 0.18 : 0.12,
                      ),
                      borderRadius: AppRadius.br12,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 20,
                      color: isSettled ? palette.secondary : color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: theme.colorScheme.onSurface,
                            decoration: isSettled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: AppSpacing.s8,
                          runSpacing: AppSpacing.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _itemSubtitleLine(expense, subtitle),
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                            if (!expenseIsPrivate(expense))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surfaceMuted,
                                  borderRadius: AppRadius.br12,
                                ),
                                child: Text(
                                  '$splitPct/${100 - splitPct}',
                                  style: AppTypography.mono(
                                    fontSize: AppTypography.caption12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (hasReceipt)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!DemoMode.instance.active &&
                                      familyService.familyId != null)
                                    Padding(
                                      key: const Key('expense-row-receipt-thumb'),
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ReceiptThumb(
                                        familyId: familyService.familyId!,
                                        fileId: evidenceFileId,
                                        size: 28,
                                      ),
                                    ),
                                  AppCustomIcon(
                                    AppCustomIconId.comprobante,
                                    size: 14,
                                    color: palette.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Recibo',
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.caption12,
                                      fontWeight: FontWeight.w600,
                                      color: palette.primary,
                                    ),
                                  ),
                                ],
                              ),
                            if (expense['settlementEvidenceFileId'] != null ||
                                expense['settlement_evidence_file_id'] != null)
                              Icon(
                                PhosphorIconsRegular.checkCircle,
                                size: 14,
                                color: palette.secondary,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isBalanceVisible
                              ? expenseBreakdownLine(
                                  expense,
                                  isMine: isMine,
                                  isSettled: isSettled,
                                )
                              : 'Desglose oculto',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            fontWeight: FontWeight.w600,
                            color: isSettled ? statusColor : palette.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _isBalanceVisible ? amount : '***',
                        style: AppTypography.mono(
                          fontWeight: FontWeight.bold,
                          fontSize: AppTypography.title22,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Builder(
                        builder: (_) {
                          final spec = expenseBadgeSpec(
                            expense,
                            DateTime.now(),
                          );
                          return StatusBadge(
                            label: spec.label,
                            tone: spec.tone,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Tocar un gasto abre primero la hoja de resumen; "Ver detalle completo"
  /// dispara el mismo OpenContainer de la tarjeta (Hero intacto, sin rutas
  /// nuevas) una vez cerrada la hoja. Cerrar la hoja no toca lista ni scroll.
  /// Tras el primer gasto (primer valor): priming calmado de avisos.
  void _primeNotificationsSoon() {
    Future<void>.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) NotificationPriming.maybeShow(context);
    });
  }

  Future<void> _openExpenseSheet(
    BuildContext cardCtx, {
    required Map<String, dynamic> expense,
    required String title,
    required String subtitle,
    required String amount,
    required bool isMine,
    required bool hasReceipt,
    required VoidCallback openDetail,
  }) async {
    final expenseId = expense['id']?.toString();
    final isPrivate = expenseIsPrivate(expense);
    final pct = expenseSplitPctA(expense);
    final purchase = expensePurchaseDate(expense);
    final spec = expenseBadgeSpec(expense, DateTime.now());
    final canRemind =
        expenseId != null && canSendExpenseReminder(expense, isMine: isMine);
    final lastSent = canRemind
        ? await ExpenseReminderStore.lastSent(expenseId)
        : null;
    if (!cardCtx.mounted) return;
    final action = await showExpenseDetailSheet(
      cardCtx,
      data: ExpenseSheetData(
        title: title,
        amount: _isBalanceVisible ? amount : '***',
        shareLabel: isPrivate
            ? 'Visibilidad'
            : (isMine
                  ? 'Parte del otro (${100 - pct}%)'
                  : 'Tu parte (${100 - pct}%)'),
        shareValue: isPrivate
            ? 'Privado, solo tú'
            : (_isBalanceVisible
                  ? '${fmtMoney(expenseOtherShare(expense), 2)} MXN'
                  : '***'),
        paidBy: subtitle,
        purchaseDate: purchase == null ? null : _ymd(purchase),
        statusLabel: spec.label,
        statusTone: spec.tone,
        hasReceipt: hasReceipt,
        canRemind: canRemind,
        lastReminder: lastSent,
        hideAmounts: !_isBalanceVisible,
        split: expenseSplitFor(
          expense,
          payerName: isMine ? 'Tú' : (_otherParentName ?? 'Otro progenitor'),
          otherName: isMine ? (_otherParentName ?? 'Otro progenitor') : 'Tú',
        ),
        timeline: expenseTimeline(
          expense,
          myUserId: authService.currentUser?.id,
          otherName: _otherParentName ?? 'Otro progenitor',
        ),
        receiptFamilyId: hasReceipt ? familyService.familyId : null,
        receiptFileId: hasReceipt
            ? (expense['evidenceFileId'] ?? expense['evidence_file_id'])
                  ?.toString()
            : null,
      ),
    );
    if (action == null || !cardCtx.mounted) return;
    switch (action) {
      case ExpenseSheetAction.fullDetail:
        openDetail();
      case ExpenseSheetAction.reminder:
        await _sendExpenseReminder(cardCtx, expense, expenseId!, lastSent);
    }
  }

  /// Recordatorio BIFF: confirmacion con texto editable; se envia por el chat
  /// familiar existente (sin backend nuevo). El "ultimo recordatorio" queda
  /// guardado solo en este dispositivo.
  Future<void> _sendExpenseReminder(
    BuildContext c,
    Map<String, dynamic> expense,
    String expenseId,
    DateTime? lastSent,
  ) async {
    if (DemoMode.instance.gate('send-reminder')) return;
    final text = await showExpenseReminderSheet(
      c,
      draft: buildExpenseReminderDraft(expense, otherName: _otherParentName),
      lastSent: lastSent,
    );
    if (text == null || !mounted) return;
    final ok = await familyService.sendChatMessage(text);
    if (!mounted) return;
    if (ok) await ExpenseReminderStore.markSent(expenseId);
    if (!mounted) return;
    showAppToast(
      context,
      ok
          ? 'Recordatorio enviado por el chat familiar.'
          : 'No se pudo enviar el recordatorio. Revisa tu conexión e inténtalo de nuevo.',
      duration: Duration(seconds: ok ? 3 : 5),
    );
  }

  void _afterReview(bool ok, String done) {
    if (!mounted) return;
    showAppToast(
      context,
      ok ? done : 'No se pudo guardar la decisión. Inténtalo de nuevo.',
      duration: Duration(seconds: ok ? 3 : 5),
    );
    // Espera a que la pagina regrese a su tarjeta antes de rehacer la lista.
    if (ok) Future<void>.delayed(kHeroDuration, _loadExpenses);
  }

  Widget _buildExpenseDetail(
    BuildContext c,
    VoidCallback close, {
    required Map<String, dynamic> expense,
    required String title,
    required String subtitle,
    required String amount,
    required String statusLabel,
    required Color statusColor,
    required Color statusBg,
    required bool isSettled,
    required bool isMine,
    String? evidenceFileId,
    String? evidenceFileName,
  }) {
    final expenseId = expense['id']?.toString();
    final settlementNotes =
        expense['settlementNotes'] ?? expense['settlement_notes'];
    final settlementEvidenceFileId =
        expense['settlementEvidenceFileId'] ??
        expense['settlement_evidence_file_id'];
    final halfAmount = expenseOtherShare(expense);
    final otherPct = 100 - expenseSplitPctA(expense);
    final state = expenseState(expense);
    final notes = expenseNotes(expense);
    final purchase = expensePurchaseDate(expense);
    final rejectReason = (expense['rejectReason'] ?? '').toString();
    final canReview =
        !isMine &&
        expenseId != null &&
        (state == ExpenseState.open || state == ExpenseState.suggested);
    final canDelete =
        isMine &&
        expenseId != null &&
        (state == ExpenseState.open || state == ExpenseState.suggested);

    final theme = Theme.of(c);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cerrar',
          icon: const Icon(PhosphorIconsRegular.x),
          onPressed: close,
        ),
        title: const Text('Detalle del gasto'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        (isSettled
                                ? AppTheme.secondaryLight
                                : AppTheme.primaryLight)
                            .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isSettled
                        ? PhosphorIconsRegular.checkCircle
                        : PhosphorIconsRegular.receipt,
                    color: isSettled
                        ? AppTheme.secondaryLight
                        : AppTheme.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Monto total:',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Text(
                      amount,
                      textAlign: TextAlign.right,
                      style: AppTypography.mono(
                        fontSize: AppTypography.title22,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                AppSpacing.v8,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      expenseIsPrivate(expense)
                          ? 'Visibilidad:'
                          : 'Parte del otro ($otherPct%):',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Text(
                      expenseIsPrivate(expense)
                          ? 'Privado, solo tú'
                          : '${fmtMoney(halfAmount, 2)} MXN',
                      textAlign: TextAlign.right,
                      style: AppTypography.mono(
                        fontSize: AppTypography.label14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Responsable:',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Estado:',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        expenseIsPrivate(expense)
                            ? 'Privado'
                            : (state == ExpenseState.open
                                  ? statusLabel
                                  : expenseStateLabel(state)),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Categoría:',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Text(
                      expenseCategoryLabel(expenseCategoryKey(expense)),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (purchase != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fecha de compra:',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.onSurfaceVariantDark
                              : AppTheme.onSurfaceVariantLight,
                        ),
                      ),
                      Text(
                        _ymd(purchase),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Comprobante:',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (evidenceFileId != null)
                          AppCustomIcon(
                            AppCustomIconId.comprobante,
                            size: 16,
                            color: isDark
                                ? AppTheme.secondaryDark
                                : AppTheme.secondaryLight,
                          )
                        else
                          Icon(
                            PhosphorIconsRegular.warning,
                            size: 16,
                            color: isDark
                                ? AppTheme.amberDark
                                : AppTheme.amberLight,
                          ),
                        AppSpacing.h4,
                        Text(
                          evidenceFileId != null ? 'Adjunto' : 'Falta',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
                if (notes != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceElevatedDark
                          : AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notas:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(notes, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                ],
                if (state == ExpenseState.rejected &&
                    rejectReason.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Motivo del rechazo: $rejectReason',
                    style: const TextStyle(
                      color: AppTheme.destructiveLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (expenseDueDate(expense) != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fecha límite:',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.onSurfaceVariantDark
                              : AppTheme.onSurfaceVariantLight,
                        ),
                      ),
                      Text(
                        '${_ymd(expenseDueDate(expense)!)}${isExpenseOverdue(expense, DateTime.now()) ? ' (vencido)' : ''}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isExpenseOverdue(expense, DateTime.now())
                              ? AppTheme.errorColor
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
                if (settlementNotes != null &&
                    settlementNotes.toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceElevatedDark
                          : AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detalle de Liquidación:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          settlementNotes.toString(),
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark
                                ? AppTheme.onSurfaceDark
                                : AppTheme.onSurfaceLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                if (evidenceFileId != null &&
                    mayBeImageReceipt(evidenceFileName) &&
                    familyService.familyId != null)
                  ReceiptHero(
                    familyId: familyService.familyId!,
                    fileId: evidenceFileId,
                  ),
                if (evidenceFileId != null &&
                    !mayBeImageReceipt(evidenceFileName)) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final familyId = familyService.familyId;
                        if (familyId == null) return;
                        final result = await openFamilyFileSecurely(
                          familyId: familyId,
                          fileId: evidenceFileId,
                          filename: evidenceFileName ?? 'comprobante',
                        );
                        if (!result.success && mounted) {
                          showAppToast(
                            context,
                            result.errorMessage ??
                                'No se pudo abrir el comprobante. Inténtalo de nuevo.',
                            duration: const Duration(seconds: 5),
                          );
                        }
                      },
                      icon: const Icon(PhosphorIconsRegular.file),
                      label: Text(
                        'Ver comprobante de gasto (${evidenceFileName ?? "archivo"})',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryLight,
                        side: BorderSide(color: AppTheme.primaryLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (evidenceFileId == null && expenseId != null) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        if (DemoMode.instance.gate('receipt-action')) return;
                        close();
                        final ok = isMine
                            ? await attachReceiptToExpense(context, expense)
                            : await requestReceiptFromOtherParent(
                                context,
                                expense,
                              );
                        if (ok && isMine) _loadExpenses();
                      },
                      icon: Icon(
                        isMine
                            ? PhosphorIconsRegular.uploadSimple
                            : PhosphorIconsRegular.envelope,
                      ),
                      label: Text(
                        isMine
                            ? 'Adjuntar comprobante'
                            : 'Solicitar comprobante',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.br12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (settlementEvidenceFileId != null) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final familyId = familyService.familyId;
                        if (familyId == null) return;
                        final result = await openFamilyFileSecurely(
                          familyId: familyId,
                          fileId: settlementEvidenceFileId.toString(),
                          filename: 'comprobante_pago',
                        );
                        if (!result.success && mounted) {
                          showAppToast(
                            context,
                            result.errorMessage ??
                                'No se pudo abrir el comprobante de pago. Inténtalo de nuevo.',
                            duration: const Duration(seconds: 5),
                          );
                        }
                      },
                      icon: Icon(
                        PhosphorIconsRegular.sealCheck,
                        color: isDark
                            ? AppTheme.secondaryDark
                            : AppTheme.secondaryLight,
                      ),
                      label: Text(
                        'Ver comprobante de pago / transferencia',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.secondaryDark
                              : AppTheme.alertCoralTextLight,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isDark
                              ? AppTheme.secondaryDark
                              : AppTheme.secondaryLight,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (expenseId != null &&
                    canSendExpenseReminder(expense, isMine: isMine)) ...[
                  FutureBuilder<DateTime?>(
                    future: ExpenseReminderStore.lastSent(expenseId),
                    builder: (ctx, snap) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (snap.data != null)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.s8,
                            ),
                            child: Text(
                              'Último recordatorio: ${reminderDateLabel(snap.data!)}',
                              key: const Key('expense-last-reminder'),
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight,
                              ),
                            ),
                          ),
                        OutlinedButton.icon(
                          key: const Key('expense-send-reminder'),
                          onPressed: () => _sendExpenseReminder(
                            c,
                            expense,
                            expenseId,
                            snap.data,
                          ),
                          icon: const Icon(PhosphorIconsRegular.bell),
                          label: const Text('Enviar recordatorio'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (canReview) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            if (DemoMode.instance.gate('review-expense')) {
                              return;
                            }
                            final reason = await showTextInputDialog(
                              context: c,
                              title: 'Rechazar gasto',
                              labelText: 'Motivo (opcional)',
                              confirmLabel: 'Rechazar',
                            );
                            if (reason == null || !c.mounted) return;
                            final ok = await familyService.reviewExpense(
                              expenseId,
                              approve: false,
                              reason: reason,
                            );
                            if (!c.mounted) return;
                            close();
                            _afterReview(ok, 'Gasto rechazado.');
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 48),
                            foregroundColor: AppTheme.destructiveLight,
                            side: const BorderSide(
                              color: AppTheme.destructiveLight,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br12,
                            ),
                          ),
                          child: const Text('Rechazar'),
                        ),
                      ),
                      AppSpacing.h12,
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (DemoMode.instance.gate('review-expense')) {
                              return;
                            }
                            final ok = await familyService.reviewExpense(
                              expenseId,
                              approve: true,
                            );
                            if (!c.mounted) return;
                            close();
                            if (ok) AppHaptics.success();
                            _afterReview(ok, 'Gasto aprobado.');
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(44, 48),
                            backgroundColor: isDark
                                ? AppTheme.secondaryDark
                                : AppTheme.secondaryLight,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br12,
                            ),
                          ),
                          child: const Text('Aprobar'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (!isSettled &&
                    !isMine &&
                    expenseId != null &&
                    state != ExpenseState.rejected &&
                    state != ExpenseState.suggested) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        close();
                        _showSettleDialog(
                          expenseId: expenseId,
                          amount: halfAmount,
                        );
                      },
                      icon: const Icon(
                        PhosphorIconsRegular.money,
                        color: Colors.white,
                      ),
                      label: Text(
                        'Liquidar mi parte (${fmtMoney(halfAmount, 2)} MXN)',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark
                            ? AppTheme.secondaryDark
                            : AppTheme.secondaryLight,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: AppSpacing.s8,
            children: [
              if (canDelete)
                TextButton(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: c,
                      builder: (dc) => AlertDialog(
                        title: const Text('¿Borrar este gasto?'),
                        content: const Text(
                          'Solo puedes borrar gastos que tú registraste y que el otro '
                          'padre o madre todavía no ha aprobado, rechazado ni liquidado. '
                          'Esta acción no se puede deshacer.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dc, false),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(dc, true),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.destructiveLight,
                            ),
                            child: const Text('Borrar'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !c.mounted) return;
                    try {
                      final ok = await familyService.deleteExpense(expenseId);
                      if (!c.mounted) return;
                      close();
                      _afterReview(ok, 'Gasto borrado.');
                    } catch (e) {
                      if (!c.mounted) return;
                      close();
                      if (!mounted) return;
                      showAppToast(
                        context,
                        'No se pudo borrar el gasto. Inténtalo de nuevo.',
                        duration: const Duration(seconds: 5),
                      );
                    }
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.destructiveLight,
                  ),
                  child: const Text('Borrar'),
                ),
              TextButton(onPressed: close, child: const Text('Cerrar')),
            ],
          ),
        ),
      ),
    );
  }
}

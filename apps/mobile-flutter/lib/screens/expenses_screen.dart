import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import '../models/expense_logic.dart';
import '../services/notification_service.dart';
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
import '../widgets/filter_chips_bar.dart';
import '../widgets/quick_actions_row.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/split_donut.dart';
import '../widgets/status_badge.dart';
import 'paywall_screen.dart';

enum ExpenseTab { all, pending, settled }

enum ExpenseStatusFilter { paid, pending, overdue, draft }

enum ExpenseView { balance, category }

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  bool _isBalanceVisible = true;
  bool _isLoading = true;
  List<dynamic> _expenses = [];
  List<Map<String, dynamic>> _children = [];
  Map<String, dynamic>? _balance;
  // Split % for party A from active custody arrangement (default 50)
  int _custodySplitPctA = 50;
  Timer? _autoRefreshTimer;
  ExpenseTab _tab = ExpenseTab.all;
  ExpenseStatusFilter? _statusFilter;
  ExpenseView _view = ExpenseView.balance;
  ExpenseDraft? _draft;

  bool _isSettledExpense(dynamic e) => isExpenseSettled(e as Map);

  List<dynamic> get _visibleExpenses => _expenses.where((e) {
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

  int get _shownCount =>
      _visibleExpenses.length + (_showDraftInList ? 1 : 0);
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
    _loadExpenses();
    // Auto-refresh pasivo en segundo plano optimizado para batería (60 segundos)
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _silentReloadExpenses();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentReloadExpenses() async {
    try {
      final results = await Future.wait([
        familyService.fetchExpensesBalance(),
        familyService.fetchExpenses(),
      ]);
      if (!mounted) return;
      setState(() {
        _balance = results[0] as Map<String, dynamic>?;
        _expenses = results[1] as List<dynamic>? ?? [];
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
    ]);
    if (!mounted) return;
    _reloadDraft();
    final rawCustody = results[3] as Map<String, dynamic>?;
    final custody = (rawCustody?['arrangement'] as Map<String, dynamic>?) ?? rawCustody;
    final pctA = custody?['expenseSplitPctA'] ?? custody?['expense_split_pct_a'];
    setState(() {
      _balance = results[0] as Map<String, dynamic>?;
      _expenses = results[1] as List<dynamic>? ?? [];
      _children = results[2] as List<Map<String, dynamic>>? ?? [];
      if (pctA != null) {
        _custodySplitPctA = (pctA as num).toInt();
      }
      _isLoading = false;
    });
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

  void _showAddExpenseDialog({ExpenseDraft? from}) {
    final resume = from ?? (_sendingDraft == null ? _draft : null);
    final descriptionController = TextEditingController(
      text: resume?.description ?? '',
    );
    final amountController = TextEditingController(
      text: resume?.amountText ?? '',
    );

    String? selectedFileName;
    Uint8List? selectedFileBytes;
    String? selectedChildId =
        resume?.childId ??
        (_children.isNotEmpty ? _children.first['id'] as String? : null);
    int splitPctA = resume?.splitPctA ?? _custodySplitPctA;
    String category = resume?.category ?? 'otros';
    DateTime? dueDate = resume?.dueDate == null
        ? null
        : DateTime.tryParse(resume!.dueDate!);
    bool submitted = false;

    ExpenseDraft currentDraft() => ExpenseDraft(
      description: descriptionController.text,
      amountText: amountController.text,
      childId: selectedChildId,
      splitPctA: splitPctA,
      category: category,
      dueDate: dueDate == null ? null : _ymd(dueDate!),
      updatedAt: DateTime.now(),
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            Future<void> pickImage(ImageSource source) async {
              final picker = ImagePicker();
              final pickedFile = await picker.pickImage(
                source: source,
                imageQuality: 85,
                maxWidth: 1920,
                maxHeight: 1920,
              );
              if (pickedFile != null) {
                final bytes = await pickedFile.readAsBytes();
                setStateDialog(() {
                  selectedFileName = pickedFile.name;
                  selectedFileBytes = bytes;
                });
              }
            }

            Future<void> pickDueDate() async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: dueDate ?? now,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 3),
                helpText: 'Fecha límite de pago',
              );
              if (picked != null) setStateDialog(() => dueDate = picked);
            }

            Future<void> pickFile() async {
              FilePickerResult? result = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
              );
              if (result != null && result.files.single.bytes != null) {
                setStateDialog(() {
                  selectedFileName = result.files.single.name;
                  selectedFileBytes = result.files.single.bytes;
                });
              } else if (result != null && result.files.single.path != null) {
                // For mobile platforms if bytes are null
                final bytes = await XFile(
                  result.files.single.path!,
                ).readAsBytes();
                setStateDialog(() {
                  selectedFileName = result.files.single.name;
                  selectedFileBytes = bytes;
                });
              }
            }

            return PopScope(
              canPop: true,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop && !submitted) _saveDraft(currentDraft());
              },
              child: AlertDialog(
              title: Text(
                resume == null ? 'Registrar Gasto' : 'Registrar Gasto (borrador)',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_children.isEmpty)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.person_add_outlined),
                        label: const Text('Agregar hijo/a para asociar gasto'),
                        onPressed: () async {
                          final name = await showTextInputDialog(
                            context: context,
                            title: 'Agregar hijo/a',
                            labelText: 'Nombre del hijo/a (ej. Mateo)',
                            textCapitalization: TextCapitalization.words,
                          );
                          if (name != null && name.isNotEmpty) {
                            final id = await familyService.createChild(name);
                            if (id != null) {
                              final refreshed =
                                  await familyService.fetchChildren();
                              setState(() {
                                _children = refreshed;
                              });
                              setStateDialog(() {
                                selectedChildId = id;
                              });
                            }
                          }
                        },
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: selectedChildId,
                        decoration: const InputDecoration(
                          labelText: 'Hijo/a',
                          border: OutlineInputBorder(),
                        ),
                        items: _children.map((child) {
                          return DropdownMenuItem<String>(
                            value: child['id'] as String,
                            child: Text(
                              child['displayName'] as String? ?? 'Hijo/a',
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setStateDialog(() {
                            selectedChildId = value;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      decoration: const InputDecoration(
                        labelText: 'Monto (\$)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Categoría',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: kExpenseCategories.map((c) {
                        return ChoiceChip(
                          label: Text(
                            c.label,
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: category == c.key,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setStateDialog(() => category = c.key);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: AppRadius.br12,
                      onTap: pickDueDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Fecha límite (opcional)',
                          suffixIcon: dueDate == null
                              ? const Icon(Icons.event_outlined)
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  tooltip: 'Quitar fecha límite',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  onPressed: () =>
                                      setStateDialog(() => dueDate = null),
                                ),
                        ),
                        child: Text(
                          dueDate == null ? 'Sin fecha límite' : _ymd(dueDate!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'División del gasto: $splitPctA% / ${100 - splitPctA}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [50, 60, 70, 99].map((preset) {
                        final isSelected = splitPctA == preset;
                        final label = preset == 99 ? '100/0' : '$preset/${100 - preset}';
                        return ChoiceChip(
                          label: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          selected: isSelected,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setStateDialog(() => splitPctA = preset);
                          },
                        );
                      }).toList(),
                    ),
                    Slider(
                      value: splitPctA.toDouble(),
                      min: 1,
                      max: 99,
                      divisions: 98,
                      label: '$splitPctA%',
                      onChanged: (v) => setStateDialog(() => splitPctA = v.round()),
                    ),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Evidencia (Opcional)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.attach_file, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                selectedFileName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              tooltip: 'Quitar archivo adjunto',
                              onPressed: () {
                                setStateDialog(() {
                                  selectedFileName = null;
                                  selectedFileBytes = null;
                                });
                              },
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: AppRadius.br16,
                              onTap: () => pickImage(ImageSource.camera),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 56),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.s12,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.22),
                                  ),
                                  borderRadius: AppRadius.br16,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.camera_alt_outlined,
                                      size: 20,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    AppSpacing.v4,
                                    Text(
                                      'Cámara',
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          AppSpacing.h8,
                          Expanded(
                            child: InkWell(
                              borderRadius: AppRadius.br16,
                              onTap: () => pickImage(ImageSource.gallery),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 56),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.s12,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.22),
                                  ),
                                  borderRadius: AppRadius.br16,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.photo_library_outlined,
                                      size: 20,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    AppSpacing.v4,
                                    Text(
                                      'Galería',
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          AppSpacing.h8,
                          Expanded(
                            child: InkWell(
                              borderRadius: AppRadius.br16,
                              onTap: pickFile,
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 56),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.s12,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.22),
                                  ),
                                  borderRadius: AppRadius.br16,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 20,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    AppSpacing.v4,
                                    Text(
                                      'Archivo',
                                      style: AppTypography.sans(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.primary,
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
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final description = descriptionController.text.trim();
                    final amount = double.tryParse(amountController.text.trim());
                    if (selectedChildId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Primero agrega un hijo o hija en la familia para registrar gastos.',
                          ),
                        ),
                      );
                      return;
                    }
                    if (description.isEmpty || amount == null) return;
                    submitted = true;
                    final draft = currentDraft();
                    Navigator.pop(context);
                    _scheduleExpenseSend(
                      draft: draft,
                      amount: amount,
                      fileBytes: selectedFileBytes,
                      fileName: selectedFileName,
                    );
                  },
                  child: const Text('Guardar'),
                ),
              ],
              ),
            );
          },
        );
      },
    );
  }

  /// Guarda el borrador local y envia a la API tras 5 s; Deshacer cancela.
  void _scheduleExpenseSend({
    required ExpenseDraft draft,
    required double amount,
    Uint8List? fileBytes,
    String? fileName,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    _saveDraft(draft); // red de seguridad si se cierra la app
    _sendingDraft = draft;
    final send = DelayedSend(
      action: () => _sendExpense(draft, amount, fileBytes, fileName, messenger),
    );
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        persist: false,
        content: const Text('Gasto guardado. Se envía en 5 segundos.'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            if (send.cancel()) {
              _sendingDraft = null;
              HapticFeedback.selectionClick();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Envío cancelado. Quedó como borrador.'),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _sendExpense(
    ExpenseDraft d,
    double amount,
    Uint8List? bytes,
    String? name,
    ScaffoldMessengerState messenger,
  ) async {
    String? fileId;
    if (bytes != null && name != null) {
      fileId = await familyService.uploadFamilyFile('receipts', bytes, name);
      if (fileId == null) {
        _sendingDraft = null;
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo subir el recibo. El gasto quedó como borrador.',
            ),
          ),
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
    );
    _sendingDraft = null;
    if (ok) {
      final familyId = familyService.familyId;
      if (familyId != null) {
        final stored = await ExpenseDraftStore.load(familyId);
        if (stored != null && stored.updatedAt == d.updatedAt) {
          await ExpenseDraftStore.clear(familyId);
        }
      }
      analyticsService.logExpenseCreated(amountMXN: amount);
      HapticFeedback.mediumImpact();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gasto registrado. Ya aparece en el balance.'),
        ),
      );
      if (mounted) _loadExpenses();
      notificationService.showExpenseNotification(
        paidBy: 'Tú',
        description: d.description,
        amount: amount,
      );
    } else {
      final limitReached = (familyService.lastExpenseError ?? '').contains(
        'free_expense_limit_reached',
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            limitReached
                ? 'Llegaste al límite de gastos del plan Gratis este mes. Con Esencial registras gastos sin límite y con 7 días de prueba.'
                : 'No se pudo enviar el gasto. Quedó como borrador.',
          ),
          action: limitReached
              ? SnackBarAction(
                  label: 'Ver planes',
                  onPressed: () {
                    if (!mounted) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PaywallScreen()),
                    );
                  },
                )
              : null,
        ),
      );
      if (mounted) setState(() {});
    }
  }

  void _showReportsDialog(BuildContext context) {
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
                        Text('Calculando 50/50 y generando reporte...'),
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
            final totalExpenses = (summary['totalExpenses'] as num? ?? 0).toDouble();
            final totalSettled = (summary['totalSettled'] as num? ?? 0).toDouble();
            final totalPending = (summary['totalPending'] as num? ?? 0).toDouble();
            final expenses = report['expenses'] as List<dynamic>? ?? [];

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E5CC9).withValues(alpha: 0.1),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(Icons.description, color: Color(0xFF0E5CC9)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estado de Cuenta Familiar',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          'Documento de Apoyo y Transparencia',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.fingerprint, size: 18, color: Color(0xFF334155)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Folio: $folio',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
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
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text('Registrado', style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF))),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${totalExpenses.toStringAsFixed(2)}',
                                    textAlign: TextAlign.right,
                                    style: AppTypography.mono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppTypography.body16,
                                      color: const Color(0xFF1E3A8A),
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
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text('Liquidado', style: TextStyle(fontSize: 12, color: Color(0xFF166534))),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${totalSettled.toStringAsFixed(2)}',
                                    textAlign: TextAlign.right,
                                    style: AppTypography.mono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppTypography.body16,
                                      color: const Color(0xFF14532D),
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
                          color: totalPending > 0 ? const Color(0xFFFFF7ED) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: totalPending > 0 ? const Color(0xFFFFEDD5) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              totalPending > 0 ? 'Saldo pendiente total:' : 'Saldos al día:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: totalPending > 0 ? const Color(0xFFC2410C) : const Color(0xFF475569),
                              ),
                            ),
                            Text(
                              '\$${totalPending.toStringAsFixed(2)} MXN',
                              textAlign: TextAlign.right,
                              style: AppTypography.mono(
                                fontSize: AppTypography.label14,
                                fontWeight: FontWeight.w700,
                                color: totalPending > 0 ? const Color(0xFF9A3412) : const Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Partidas de gasto registradas:',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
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
                                isSettled ? Icons.check_circle_outline : Icons.schedule_outlined,
                                size: 16,
                                color: isSettled ? const Color(0xFF16A34A) : const Color(0xFFEA580C),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  desc,
                                  style: TextStyle(
                                    fontSize: 12,
                                    decoration: isSettled ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ),
                              Text(
                                '\$${amt.toStringAsFixed(2)}',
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
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                OutlinedButton.icon(
                  onPressed: () {
                    final clipboardText = '''
==============================================
ESTADO DE CUENTA COPARENTING MX
Folio: $folio
Generado por: ${report['generatedBy']}
Fecha: ${DateTime.now().toLocal().toString().split('.')[0]}
----------------------------------------------
Total Registrado: \$${totalExpenses.toStringAsFixed(2)} MXN
Total Liquidado:  \$${totalSettled.toStringAsFixed(2)} MXN
Saldo Pendiente:  \$${totalPending.toStringAsFixed(2)} MXN
----------------------------------------------
Partidas:
${expenses.map((e) => "- ${e['description']}: \$${(e['amountMXN'] as num? ?? 0).toStringAsFixed(2)} MXN [${e['status'] == 'settled' ? 'LIQUIDADO' : 'PENDIENTE'}]").join('\n')}
==============================================
${report['legalNotice']}
''';
                    Clipboard.setData(ClipboardData(text: clipboardText));
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Reporte copiado al portapapeles.'),
                        backgroundColor: Color(0xFF0E5CC9),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copiar'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0E5CC9),
                  ),
                  onPressed: () => _exportLegalReportDocument(context, report),
                  icon: const Icon(Icons.file_download_outlined, size: 16),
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

  Future<void> _exportLegalReportDocument(BuildContext dialogCtx, Map<String, dynamic> report) async {
    final expensesList = (report['expenses'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final summary = report['summary'] as Map<String, dynamic>? ?? {};
    final balanceMap = {
      'theyOwe': summary['totalPending'] ?? 0.0,
      'iOwe': 0.0,
    };
    final childName = expensesList.isNotEmpty ? (expensesList.first['childName'] ?? '') : '';

    AppHaptics.selection();
    if (mounted) {
      Navigator.pop(dialogCtx);
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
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
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.description_outlined,
                        color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF0E5CC9),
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
                              color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                        : const Color(0xFFEFF6FF),
                    child: Icon(
                      Icons.download_rounded,
                      color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF0E5CC9),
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
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF94A3B8)),
                  onTap: () async {
                    AppHaptics.selection();
                    Navigator.pop(sheetCtx);
                    try {
                      final path = await pdfReportService.downloadExpensesReportToDevice(
                        familyName: 'Familia CoParenting',
                        expenses: expensesList,
                        balance: balanceMap,
                        childName: childName,
                      );
                      AppHaptics.success();
                      if (mounted && path != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('✓ Reporte guardado en Descargas'),
                            backgroundColor: const Color(0xFF16A34A),
                            behavior: SnackBarBehavior.floating,
                            action: SnackBarAction(
                              label: 'ABRIR',
                              textColor: Colors.white,
                              onPressed: () {
                                OpenFilex.open(path);
                              },
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al descargar reporte: $e')),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark
                        ? const Color(0xFF064E3B).withValues(alpha: 0.45)
                        : const Color(0xFFDCFCE7),
                    child: Icon(
                      Icons.mark_chat_unread_rounded,
                      color: isSheetDark ? const Color(0xFF34D399) : const Color(0xFF16A34A),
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
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF94A3B8)),
                  onTap: () async {
                    AppHaptics.success();
                    Navigator.pop(sheetCtx);
                    try {
                      await pdfReportService.generateAndShareWithFormalMessage(
                        familyName: 'Familia CoParenting',
                        expenses: expensesList,
                        balance: balanceMap,
                        childName: childName,
                      );
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al compartir por WhatsApp: $e')),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSheetDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSheetDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    child: Icon(
                      Icons.print_rounded,
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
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
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF94A3B8)),
                  onTap: () async {
                    AppHaptics.selection();
                    Navigator.pop(sheetCtx);
                    try {
                      await pdfReportService.generateAndShareExpensesReport(
                        familyName: 'Familia CoParenting',
                        expenses: expensesList,
                        balance: balanceMap,
                        childName: childName,
                      );
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al exportar documento PDF: $e')),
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
    final notesController = TextEditingController(text: 'Transferencia SPEI');
    String? selectedFileName;
    Uint8List? selectedFileBytes;

    final isSingle = expenseId != null;
    final titleText = isSingle ? 'Liquidar Gasto' : 'Saldar Deuda Total';
    final amountText = amount != null ? '\$${amount.toStringAsFixed(2)} MXN' : '';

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
              final result = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
              );
              if (result != null && result.files.isNotEmpty) {
                final file = result.files.first;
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
                      color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(Icons.payments_outlined, color: Color(0xFF16A34A)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titleText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Monto a saldar:',
                              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              amountText,
                              style: AppTypography.mono(
                                fontSize: AppTypography.title22,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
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
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    if (selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                selectedFileName!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF166534),
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18, color: Color(0xFF166534)),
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
                              onTap: () => pickEvidenceImage(ImageSource.camera),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.camera_alt_outlined, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Cámara', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => pickEvidenceImage(ImageSource.gallery),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.photo_outlined, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Galería', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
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
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.attach_file, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Archivo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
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
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setStateDialog(() => isSubmitting = true);
                          String? uploadedEvidenceId;
                          if (selectedFileBytes != null && selectedFileName != null) {
                            uploadedEvidenceId = await familyService.uploadFamilyFile(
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
                            analyticsService.logExpenseSettled(amountMXN: 0);
                            playServices.recordMilestoneAndRequestReview('expense_settled');
                            HapticFeedback.mediumImpact();
                            notificationService.showNotification(
                              title: 'Liquidación registrada',
                              body: 'Se ha registrado la liquidación de gastos exitosamente.',
                              payload: 'expenses',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('¡Liquidación registrada exitosamente!'),
                                  backgroundColor: Color(0xFF16A34A),
                                ),
                              );
                            }
                            _loadExpenses();
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Error al registrar la liquidación.'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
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

    final isDark = theme.brightness == Brightness.dark;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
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
              'CoParenting MX',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754)),
            tooltip: 'Actualizar',
            onPressed: _loadExpenses,
          ),
          IconButton(
            icon: Icon(
              _isBalanceVisible ? Icons.visibility : Icons.visibility_off,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754),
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
              Icons.notifications_outlined,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754),
            ),
            tooltip: 'Centro de actividad',
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: _isLoading
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  ShimmerListCard(),
                  ShimmerListCard(),
                  ShimmerListCard(),
                  ShimmerListCard(),
                ],
              ),
            )
          : (familyService.failedFetches.contains('expenses') && _expenses.isEmpty)
          ? ErrorRetryCard(onRetry: _loadExpenses)
          : RefreshIndicator(
              onRefresh: _loadExpenses,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                children: [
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
                        Text(
                          'ESTADO DE CUENTA',
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        AppSpacing.v8,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                'Balance del Mes',
                                style: AppTypography.sans(
                                  fontSize: AppTypography.title22,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppTheme.onSurfaceDark
                                      : AppTheme.onSurfaceLight,
                                ),
                              ),
                            ),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  _isBalanceVisible
                                      ? '\$${(theyOwe - iOwe).abs().toStringAsFixed(0)}'
                                      : '***',
                                  textAlign: TextAlign.right,
                                  style: AppTypography.mono(
                                    fontSize: AppTypography.display44,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                    color: (theyOwe - iOwe).abs() < 0.01
                                        ? (isDark
                                            ? AppTheme.onSurfaceDark
                                            : AppTheme.onSurfaceLight)
                                        : (theyOwe >= iOwe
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
                        AppSpacing.v12,
                        Row(
                          children: [
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Te deben',
                                _isBalanceVisible
                                    ? '\$${theyOwe.toStringAsFixed(2)}'
                                    : '***',
                                isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
                                Icons.arrow_downward,
                              ),
                            ),
                            AppSpacing.h12,
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Tú debes',
                                _isBalanceVisible
                                    ? '\$${iOwe.toStringAsFixed(2)}'
                                    : '***',
                                isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
                                Icons.arrow_upward,
                              ),
                            ),
                          ],
                        ),
                        AppSpacing.v12,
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
                              final isM = (e['paidByUserId'] ?? e['paid_by_user_id']) == myUserId;
                              final a = double.tryParse((e['amountMXN'] ?? e['amount_mxn'] ?? '0').toString()) ?? 0.0;
                              if (isM) {
                                totalMine += a;
                              } else {
                                totalOther += a;
                              }
                            }
                            final totalSpent = totalMine + totalOther;
                            if (totalSpent <= 0) return const SizedBox.shrink();
                            final pctM = ((totalMine / totalSpent) * 100).round();
                            return Container(
                              margin: const EdgeInsets.only(top: AppSpacing.s12),
                              padding: const EdgeInsets.all(AppSpacing.s12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppTheme.surfaceElevatedDark
                                    : const Color(0xFFF1F5F9),
                                borderRadius: AppRadius.br16,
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
                                    _view == ExpenseView.balance
                                        ? 'Reparto: aporte total \$${totalSpent.toStringAsFixed(0)}'
                                        : 'Gasto por categoría: \$${totalSpent.toStringAsFixed(0)}',
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.caption12,
                                      color: isDark
                                          ? AppTheme.onSurfaceVariantDark
                                          : AppTheme.onSurfaceVariantLight,
                                    ),
                                  ),
                                  AppSpacing.v8,
                                  _view == ExpenseView.category
                                      ? _buildCategoryDonut()
                                      : SplitDonut(
                                    centerLabel: '$pctM%',
                                    segments: [
                                      DonutSegment('Tú', totalMine, theme.colorScheme.primary),
                                      DonutSegment(
                                        'Otro padre/madre',
                                        totalOther,
                                        isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        AppSpacing.v12,
                        if (iOwe > 0) ...[
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _showSettleDialog(amount: iOwe.toDouble()),
                              icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                              label: Text(
                                'Saldar \$${iOwe.toStringAsFixed(2)} MXN vía SPEI / CoDi',
                                style: AppTypography.sans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTypography.label14,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(44, 48),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.br16,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                              ),
                            ),
                          ),
                          AppSpacing.v12,
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _loadExpenses,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isDark
                                        ? AppTheme.outlineDark
                                        : AppTheme.outlineLight,
                                  ),
                                  foregroundColor: isDark
                                      ? AppTheme.onSurfaceDark
                                      : AppTheme.onSurfaceLight,
                                  minimumSize: const Size(44, 48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.br16,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.s12,
                                  ),
                                ),
                                child: Text(
                                  'Consultar Balance',
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.label14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppTheme.onSurfaceDark
                                        : AppTheme.onSurfaceLight,
                                  ),
                                ),
                              ),
                            ),
                            AppSpacing.h12,
                            Expanded(
                              child: iOwe > 0
                                  ? OutlinedButton(
                                      onPressed: () => _showReportsDialog(context),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: theme.colorScheme.primary
                                            .withValues(alpha: 0.08),
                                        side: BorderSide(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.28),
                                        ),
                                        foregroundColor: theme.colorScheme.primary,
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
                                      onPressed: () => _showReportsDialog(context),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: theme.colorScheme.primary,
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
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1C1E22) : Colors.white,
                      borderRadius: AppRadius.br16,
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF2B303A)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'División rápida del gasto:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '$_custodySplitPctA% / ${100 - _custodySplitPctA}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [50, 60, 70, 100].map((pct) {
                            final isActive = _custodySplitPctA == pct;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: pct == 100 ? 0 : 8),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _custodySplitPctA = pct);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? (isDark ? const Color(0xFF242830) : const Color(0xFFEFF6FF))
                                          : (isDark ? const Color(0xFF181A1F) : const Color(0xFFF8FAFC)),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isActive
                                            ? (isDark ? const Color(0xFF3B82F6) : const Color(0xFF2563EB))
                                            : (isDark ? const Color(0xFF2E3440) : const Color(0xFFE2E8F0)),
                                        width: isActive ? 1.4 : 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      '$pct/${100 - pct}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                        color: isActive
                                            ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8))
                                            : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QuickActionsRow(
                          actions: [
                            QuickAction(
                              icon: Icons.add_circle_outline,
                              label: 'Agregar gasto',
                              onTap: _showAddExpenseDialog,
                            ),
                            QuickAction(
                              icon: Icons.upload_file_outlined,
                              label: 'Subir comprobante',
                              onTap: () async {
                                final target = await pickExpenseWithoutReceipt(
                                  context,
                                  _expenses,
                                  myUserId,
                                );
                                if (target == null || !context.mounted) return;
                                if (await attachReceiptToExpense(
                                  context,
                                  target,
                                )) {
                                  _loadExpenses();
                                }
                              },
                            ),
                            QuickAction(
                              icon: Icons.handshake_outlined,
                              label: 'Liquidar',
                              onTap: () {
                                if (iOwe > 0) {
                                  _showSettleDialog(amount: iOwe.toDouble());
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('No tienes saldo por liquidar.'),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        AppSpacing.v16,
                        AppSegmentedTabs<ExpenseTab>(
                          values: ExpenseTab.values,
                          value: _tab,
                          labelOf: (t) => switch (t) {
                            ExpenseTab.all => 'Todos',
                            ExpenseTab.pending => 'Pendientes',
                            ExpenseTab.settled => 'Liquidados',
                          },
                          onChanged: (t) => setState(() => _tab = t),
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
                        if (_expenses.isEmpty && _draft == null)
                          AppEmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'Aún no hay gastos',
                            message: 'Registren juntos lo que necesita su hijo/a y el reparto queda claro para ambos.',
                            actionLabel: 'Agrega tu primer gasto',
                            onAction: _showAddExpenseDialog,
                          )
                        else if (_visibleExpenses.isEmpty && !_showDraftInList)
                          AppEmptyState(
                            icon: Icons.filter_list_off,
                            title: 'Sin gastos con este filtro',
                            message: 'Cambia o limpia los filtros para ver el resto.',
                            actionLabel: 'Limpiar filtros',
                            onAction: () => setState(() {
                              _tab = ExpenseTab.all;
                              _statusFilter = null;
                            }),
                          ),
                        ..._visibleExpenses.map((expense) {
                          final isMine =
                              (expense['paidByUserId'] ??
                                  expense['paid_by_user_id']) ==
                              myUserId;
                          final amount =
                              double.tryParse(
                                (expense['amountMXN'] ??
                                        expense['amount_mxn'] ??
                                        '0')
                                    .toString(),
                              ) ??
                              0.0;
                          return _buildExpenseItem(
                            context,
                            expense: expense as Map<String, dynamic>,
                            title: expense['description'] ?? 'Gasto',
                            subtitle: isMine ? 'Tú pagaste' : 'Otro pagó',
                            amount: '\$${amount.toStringAsFixed(2)}',
                            icon: Icons.receipt,
                            color: isMine
                                ? theme.colorScheme.primary
                                : theme.colorScheme.secondary,
                            evidenceFileName:
                                expense['evidenceFileName'] ??
                                expense['evidence_file_name'] ??
                                expense['description'] ??
                                'comprobante',
                            evidenceFileId:
                                expense['evidenceFileId'] ??
                                expense['evidence_file_id'],
                          );
                        }),
                      ],
                    ),
                  ),
                  SizedBox(height: bottomInset > 0 ? bottomInset + 144 : 144),
                ],
              ),
            ),
          ),
      floatingActionButton: _expenses.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: bottomInset > 80
                    ? bottomInset - 20
                    : (bottomInset > 0 ? bottomInset + 72 : 80),
              ),
              child: FloatingActionButton.extended(
                heroTag: null,
                onPressed: _showAddExpenseDialog,
                backgroundColor: theme.colorScheme.primary,
                icon: const Icon(Icons.receipt_long, color: Colors.white),
                label: const Text(
                  'Registrar Gasto',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
    );
  }

  Widget _buildCategoryDonut() {
    final totals = <String, double>{};
    for (final e in _expenses) {
      final k = expenseCategoryKey(e as Map);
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
    final top = segments.isEmpty ? 0 : (segments.first.value / total * 100).round();
    return SplitDonut(centerLabel: '$top%', segments: segments);
  }

  Widget _buildDraftItem(BuildContext context) {
    final d = _draft!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final amount = double.tryParse(d.amountText.trim());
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Este gasto se está enviando.')),
            );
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
                    amount == null ? '-' : '\$${amount.toStringAsFixed(2)}',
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
                icon: const Icon(Icons.delete_outline),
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
        color: isDark ? const Color(0xFF242830) : const Color(0xFFF8FAFC),
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: isDark ? const Color(0xFF2E3440) : const Color(0xFFE2E8F0),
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
    final bool isMine = subtitle.startsWith('Tú');
    final String rawStatus = (expense['status'] as String? ?? 'pending').toLowerCase();
    final bool isSettled = rawStatus == 'settled';

    final String statusLabel = isSettled
        ? 'Liquidado'
        : (isMine ? 'Tú pagaste' : 'Pendiente');

    final Color statusColor = isSettled
        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A))
        : (isMine
            ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE))
            : (isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C)));

    final Color statusBg = isSettled
        ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.45) : const Color(0xFFDCFCE7))
        : (isMine
            ? (isDark ? const Color(0xFF1E3A8A).withValues(alpha: 0.45) : const Color(0xFFEFF6FF))
            : (isDark ? const Color(0xFF7C2D12).withValues(alpha: 0.45) : const Color(0xFFFFF7ED)));

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      color: isDark ? const Color(0xFF111827) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isSettled
              ? (isDark ? const Color(0xFF065F46) : const Color(0xFFDCFCE7))
              : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE8EBF4)),
        ),
      ),
      child: InkWell(
        borderRadius: AppRadius.br24,
        onTap: () => _showExpenseDetail(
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isSettled ? const Color(0xFF16A34A) : color,
                  shape: BoxShape.circle,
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
                        decoration: isSettled ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _itemSubtitleLine(expense, subtitle),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754),
                            ),
                          ),
                        ),
                        if (evidenceFileId != null) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.attach_file,
                            size: 13,
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                          ),
                        ],
                        if (expense['settlementEvidenceFileId'] != null ||
                            expense['settlement_evidence_file_id'] != null) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.check_circle,
                            size: 13,
                            color: isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A),
                          ),
                        ],
                      ],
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
                      fontSize: AppTypography.body16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Builder(
                    builder: (_) {
                      final overdue = isExpenseOverdue(expense, DateTime.now());
                      return StatusBadge(
                        label: isSettled
                            ? 'Pagado'
                            : (overdue ? 'Vencido' : 'Pendiente'),
                        tone: isSettled
                            ? BadgeTone.success
                            : (overdue ? BadgeTone.danger : BadgeTone.warning),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExpenseDetail({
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
    final settlementNotes = expense['settlementNotes'] ?? expense['settlement_notes'];
    final settlementEvidenceFileId =
        expense['settlementEvidenceFileId'] ?? expense['settlement_evidence_file_id'];
    final halfAmount = (double.tryParse(
              (expense['amountMXN'] ?? expense['amount_mxn'] ?? '0').toString(),
            ) ??
            0.0) /
        2;

    showDialog(
      context: context,
      builder: (c) {
        final theme = Theme.of(c);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (isSettled ? const Color(0xFF16A34A) : const Color(0xFF0058BE))
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSettled ? Icons.check_circle : Icons.receipt_long,
                color: isSettled ? const Color(0xFF16A34A) : const Color(0xFF0058BE),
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
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                    'Parte de cada uno (50%):',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: isDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  Text(
                    '\$${halfAmount.toStringAsFixed(2)} MXN',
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
                  const Text('Responsable:', style: TextStyle(color: Color(0xFF64748B))),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0B1C30),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Estado:', style: TextStyle(color: Color(0xFF64748B))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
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
                  const Text('Categoría:', style: TextStyle(color: Color(0xFF64748B))),
                  Text(
                    expenseCategoryLabel(expenseCategoryKey(expense)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              if (expenseDueDate(expense) != null) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Fecha límite:', style: TextStyle(color: Color(0xFF64748B))),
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
              if (settlementNotes != null && settlementNotes.toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalle de Liquidación:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        settlementNotes.toString(),
                        style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              if (evidenceFileId != null) ...[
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.errorMessage ?? 'No se pudo abrir el comprobante',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.file_present),
                    label: Text('Ver comprobante de gasto (${evidenceFileName ?? "archivo"})'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0058BE),
                      side: const BorderSide(color: Color(0xFF0058BE)),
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
                      Navigator.pop(c);
                      final ok = isMine
                          ? await attachReceiptToExpense(context, expense)
                          : await requestReceiptFromOtherParent(context, expense);
                      if (ok && isMine) _loadExpenses();
                    },
                    icon: Icon(
                      isMine ? Icons.upload_file_outlined : Icons.mark_email_unread_outlined,
                    ),
                    label: Text(
                      isMine ? 'Adjuntar comprobante' : 'Solicitar comprobante',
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.errorMessage ?? 'No se pudo abrir el comprobante de pago',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.verified, color: Color(0xFF16A34A)),
                    label: const Text(
                      'Ver comprobante de pago / transferencia',
                      style: TextStyle(color: Color(0xFF16A34A)),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF16A34A)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (!isSettled && !isMine && expenseId != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      _showSettleDialog(
                        expenseId: expenseId,
                        amount: halfAmount,
                      );
                    },
                    icon: const Icon(Icons.payments_outlined, color: Colors.white),
                    label: Text('Liquidar mi parte (\$${halfAmount.toStringAsFixed(2)} MXN)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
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
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cerrar'),
          ),
        ],
        );
      },
    );
  }
}


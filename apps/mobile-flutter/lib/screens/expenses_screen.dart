import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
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
import '../widgets/empty_state_card.dart';
import 'paywall_screen.dart';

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

  void _showAddExpenseDialog() {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();

    String? selectedFileName;
    Uint8List? selectedFileBytes;
    String? selectedChildId = _children.isNotEmpty
        ? _children.first['id'] as String?
        : null;
    int splitPctA = _custodySplitPctA; // pre-fill from custody arrangement

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool isSubmitting = false;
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

            return AlertDialog(
              title: const Text('Registrar Gasto'),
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
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'División del gasto: $splitPctA% / ${100 - splitPctA}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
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
                              fontSize: 11.5,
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
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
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
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.camera_alt,
                              color: Colors.blueGrey,
                            ),
                            onPressed: () => pickImage(ImageSource.camera),
                            tooltip: 'Cámara',
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.photo_library,
                              color: Colors.blueGrey,
                            ),
                            onPressed: () => pickImage(ImageSource.gallery),
                            tooltip: 'Galería',
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.picture_as_pdf,
                              color: Colors.blueGrey,
                            ),
                            onPressed: pickFile,
                            tooltip: 'Archivo',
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
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final description = descriptionController.text.trim();
                          final amountText = amountController.text.trim();
                          final amount = double.tryParse(amountText);

                          if (description.isEmpty ||
                              amount == null ||
                              selectedChildId == null) {
                            if (selectedChildId == null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Primero agrega un hijo o hija en la familia para registrar gastos.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          setStateDialog(() => isSubmitting = true);

                          String? uploadedFileId;
                          if (selectedFileBytes != null &&
                              selectedFileName != null) {
                            uploadedFileId = await familyService
                                .uploadFamilyFile(
                                  'receipts',
                                  selectedFileBytes!,
                                  selectedFileName!,
                                );
                            if (uploadedFileId == null) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Error al subir la evidencia.',
                                    ),
                                  ),
                                );
                              }
                            }
                          }

                          final success = await familyService.createExpense(
                            childId: selectedChildId!,
                            description: description,
                            amountMXN: amount,
                            evidenceFileId: uploadedFileId,
                            splitPctA: splitPctA,
                          );
                          setStateDialog(() => isSubmitting = false);

                          if (success) {
                            analyticsService.logExpenseCreated(amountMXN: amount);
                            HapticFeedback.mediumImpact();
                            if (context.mounted) Navigator.pop(context);
                            _loadExpenses();
                            notificationService.showExpenseNotification(
                              paidBy: 'Tú',
                              description: description,
                              amount: amount,
                            );
                          } else {
                            if (context.mounted) {
                              final limitReached =
                                  (familyService.lastExpenseError ?? '')
                                      .contains('free_expense_limit_reached');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    limitReached
                                        ? 'Llegaste al límite de gastos del plan Gratis este mes. Con Esencial registras gastos sin límite y con 7 días de prueba.'
                                        : 'Error al crear gasto (¿Falta registrar un hijo en la familia?)',
                                  ),
                                  action: limitReached
                                      ? SnackBarAction(
                                          label: 'Ver planes',
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const PaywallScreen(),
                                              ),
                                            );
                                          },
                                        )
                                      : null,
                                ),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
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
                        Text('Generando reporte formal...'),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E5CC9).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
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
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.fingerprint, size: 18, color: Color(0xFF334155)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Folio: $folio',
                                style: const TextStyle(
                                  fontSize: 11,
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
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Registrado', style: TextStyle(fontSize: 11, color: Color(0xFF1E40AF))),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${totalExpenses.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E3A8A)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Liquidado', style: TextStyle(fontSize: 11, color: Color(0xFF166534))),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${totalSettled.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF14532D)),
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: totalPending > 0 ? const Color(0xFFFFF7ED) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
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
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: totalPending > 0 ? const Color(0xFF9A3412) : const Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Partidas de gasto registradas:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...expenses.map((e) {
                        final desc = e['description'] ?? 'Gasto';
                        final amt = (e['amountMXN'] as num? ?? 0).toDouble();
                        final status = e['status'] as String? ?? 'pending';
                        final isSettled = status == 'settled';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Row(
                            children: [
                              Icon(
                                isSettled ? Icons.check_circle : Icons.schedule,
                                size: 14,
                                color: isSettled ? const Color(0xFF16A34A) : const Color(0xFFEA580C),
                              ),
                              const SizedBox(width: 6),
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
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
                        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final sheetTheme = Theme.of(sheetCtx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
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
                    const SizedBox(width: 14),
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
                const SizedBox(height: 18),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
                      fontSize: 11,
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
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
                      fontSize: 11,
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
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
                      fontSize: 11,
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.payments_outlined, color: Color(0xFF16A34A)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titleText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                          borderRadius: BorderRadius.circular(10),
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
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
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
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    if (selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                selectedFileName!,
                                style: const TextStyle(
                                  fontSize: 13,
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
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => pickEvidenceImage(ImageSource.camera),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.camera_alt_outlined, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Cámara', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => pickEvidenceImage(ImageSource.gallery),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.photo_outlined, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Galería', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: pickEvidenceFile,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.attach_file, size: 20, color: Color(0xFF334155)),
                                    SizedBox(height: 4),
                                    Text('Archivo', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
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

    final netBalance = (theyOwe.toDouble()) - (iOwe.toDouble());
    final splitB = 100 - _custodySplitPctA;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'Libro Mayor de Gastos',
          style: AppTheme.displaySerif(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isBalanceVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754),
              size: 20,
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
              size: 20,
            ),
            tooltip: 'Centro de actividad',
            onPressed: () => openActivityCenter(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? Padding(
              padding: const EdgeInsets.all(16.0),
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
          : RefreshIndicator(
              onRefresh: _loadExpenses,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                children: [
                  // ── Libro Mayor Financiero (Family Financial Ledger) ──
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.28)
                              : const Color(0xFF111622).withValues(alpha: 0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Encabezado de proporción acordada
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF172030) : const Color(0xFFF0EDE6),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.balance_rounded,
                                size: 15,
                                color: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'ACUERDO DE CORRESPONSABILIDAD FINANCIERA',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 0.9,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                                  ),
                                ),
                              ),
                              Text(
                                '$_custodySplitPctA% / $splitB%',
                                style: AppTheme.monoFigures(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Cuerpo del balance neto y columnas
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'POSICIÓN NETA CONCILIADA',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            letterSpacing: 1.0,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          !_isBalanceVisible
                                              ? '\$ •••• MXN'
                                              : '${netBalance >= 0 ? '+' : '-'}\$${netBalance.abs().toStringAsFixed(2)} MXN',
                                          style: AppTheme.monoFigures(
                                            fontSize: 27,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: netBalance == 0
                                          ? (isDark ? const Color(0xFF1F2A3D) : const Color(0xFFF0EDE6))
                                          : netBalance > 0
                                              ? (isDark ? const Color(0xFF0F2926) : const Color(0xFFCCFBF1))
                                              : (isDark ? const Color(0xFF2D1E12) : const Color(0xFFFEF3C7)),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      netBalance == 0
                                          ? 'Al corriente'
                                          : (netBalance > 0 ? 'Saldo a favor' : 'Por liquidar'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: netBalance == 0
                                            ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577))
                                            : netBalance > 0
                                                ? (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E))
                                                : (isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              // Barra visual animada de proporción de corresponsabilidad
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0.0,
                                  end: (_custodySplitPctA.clamp(10, 90)) / 100.0,
                                ),
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (context, ratio, _) {
                                  final flexA = (ratio * 100).round().clamp(1, 99);
                                  final flexB = (100 - flexA).clamp(1, 99);
                                  return Column(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(999),
                                        child: SizedBox(
                                          height: 6,
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: flexA,
                                                child: Container(
                                                  color: isDark
                                                      ? const Color(0xFF2DD4BF)
                                                      : const Color(0xFF0F766E),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              Expanded(
                                                flex: flexB,
                                                child: Container(
                                                  color: isDark
                                                      ? const Color(0xFFF59E0B)
                                                      : const Color(0xFFB45309),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Tú ($_custodySplitPctA%)',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? const Color(0xFF2DD4BF)
                                                  : const Color(0xFF0F766E),
                                            ),
                                          ),
                                          Text(
                                            'Co-padre/madre ($splitB%)',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? const Color(0xFFF59E0B)
                                                  : const Color(0xFFB45309),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              Container(
                                height: 1,
                                color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFECE8E0),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildBalanceCard(
                                      context,
                                      'A tu favor (Te deben)',
                                      _isBalanceVisible
                                          ? '\$${theyOwe.toStringAsFixed(2)}'
                                          : '\$ ••••',
                                      isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                                      Icons.south_west_rounded,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 40,
                                    margin: const EdgeInsets.symmetric(horizontal: 14),
                                    color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
                                  ),
                                  Expanded(
                                    child: _buildBalanceCard(
                                      context,
                                      'Por liquidar (Debes)',
                                      _isBalanceVisible
                                          ? '\$${iOwe.toStringAsFixed(2)}'
                                          : '\$ ••••',
                                      isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
                                      Icons.north_east_rounded,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (iOwe > 0) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () => _showSettleDialog(amount: iOwe.toDouble()),
                                    icon: const Icon(Icons.payments_outlined, size: 17),
                                    label: Text(
                                      'Registrar Liquidación (\$${iOwe.toStringAsFixed(2)} MXN)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
                                      foregroundColor: isDark ? const Color(0xFF0B0F17) : Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showReportsDialog(context),
                                  icon: Icon(
                                    Icons.verified_user_outlined,
                                    size: 16,
                                    color: theme.colorScheme.primary,
                                  ),
                                  label: Text(
                                    'Exportar Estado de Cuenta Certificado (SHA-256)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color: isDark ? const Color(0xFF2B3B54) : const Color(0xFFD5CFC4),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Movimientos Documentados',
                              style: AppTheme.displaySerif(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              'PLANTILLAS 1-TOQUE',
                              style: AppTheme.monoFigures(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildQuickExpenseChip(
                                context,
                                icon: Icons.school_outlined,
                                label: '+ Colegiatura',
                                onTap: _showAddExpenseDialog,
                              ),
                              const SizedBox(width: 8),
                              _buildQuickExpenseChip(
                                context,
                                icon: Icons.medical_services_outlined,
                                label: '+ Médico / Farmacia',
                                onTap: _showAddExpenseDialog,
                              ),
                              const SizedBox(width: 8),
                              _buildQuickExpenseChip(
                                context,
                                icon: Icons.checkroom_outlined,
                                label: '+ Uniforme / Ropa',
                                onTap: _showAddExpenseDialog,
                              ),
                              const SizedBox(width: 8),
                              _buildQuickExpenseChip(
                                context,
                                icon: Icons.restaurant_outlined,
                                label: '+ Alimentación',
                                onTap: _showAddExpenseDialog,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_expenses.isEmpty)
                          EmptyStateCard(
                            isCompact: true,
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Cuentas claras y al día',
                            description: 'No hay gastos pendientes este mes. Registra colegiaturas, medicamentos o uniformes compartidos para conciliar con transparencia.',
                            actionLabel: 'Registrar Gasto',
                            onActionPressed: _showAddExpenseDialog,
                          ),
                        ..._expenses.map((expense) {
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
                  SizedBox(height: bottomInset > 0 ? bottomInset + 120 : 120),
                ],
              ),
            ),
          ),
      floatingActionButton: _expenses.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset + 56 : 60),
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

  Widget _buildQuickExpenseChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF25334A) : const Color(0xFFE2DDD3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(trendIcon, size: 13, color: amountColor),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          amount,
          style: AppTheme.monoFigures(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: amountColor,
          ),
        ),
      ],
    );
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
      margin: const EdgeInsets.only(bottom: 10),
      color: isDark ? const Color(0xFF111827) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSettled
              ? (isDark ? const Color(0xFF065F46) : const Color(0xFFDCFCE7))
              : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE8EBF4)),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                        decoration: isSettled ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF424754),
                          ),
                        ),
                        if (evidenceFileId != null) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.attach_file,
                            size: 13,
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                          ),
                        ],
                        if (expense['settlementEvidenceFileId'] != null ||
                            expense['settlement_evidence_file_id'] != null) ...[
                          const SizedBox(width: 6),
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
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSettled) ...[
                          const Icon(Icons.check, size: 12, color: Color(0xFF16A34A)),
                          const SizedBox(width: 2),
                        ],
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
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
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (isSettled ? const Color(0xFF16A34A) : const Color(0xFF0058BE))
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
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
                  fontSize: 18,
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
                  const Text('Monto total:', style: TextStyle(color: Color(0xFF64748B))),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0B1C30),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Parte de cada uno (50%):',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  Text(
                    '\$${halfAmount.toStringAsFixed(2)} MXN',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
              if (settlementNotes != null && settlementNotes.toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalle de Liquidación:',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        settlementNotes.toString(),
                        style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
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
                        borderRadius: BorderRadius.circular(10),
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
                        borderRadius: BorderRadius.circular(10),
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
                        borderRadius: BorderRadius.circular(10),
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
      ),
    );
  }
}


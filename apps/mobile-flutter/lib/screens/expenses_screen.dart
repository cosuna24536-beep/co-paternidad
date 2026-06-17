import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/family_file_opener.dart';
import '../widgets/app_feedback.dart';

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

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
    });
    final results = await Future.wait([
      familyService.fetchExpensesBalance(),
      familyService.fetchExpenses(),
      familyService.fetchChildren(),
    ]);
    setState(() {
      _balance = results[0] as Map<String, dynamic>?;
      _expenses = results[1] as List<dynamic>? ?? [];
      _children = results[2] as List<Map<String, dynamic>>? ?? [];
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

    showDialog(
      context: context,
      builder: (context) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            Future<void> pickImage(ImageSource source) async {
              final picker = ImagePicker();
              final pickedFile = await picker.pickImage(source: source);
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
                    const SizedBox(height: 24),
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
                        padding: const EdgeInsets.all(8),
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
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () {
                                setStateDialog(() {
                                  selectedFileName = null;
                                  selectedFileBytes = null;
                                });
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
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
                          );
                          setStateDialog(() => isSubmitting = false);

                          if (success) {
                            if (context.mounted) Navigator.pop(context);
                            _loadExpenses();
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Error al crear gasto (¿Falta registrar un hijo en la familia?)',
                                  ),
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
    final total = _expenses.fold<double>(0, (sum, expense) {
      final amount =
          double.tryParse(
            (expense['amountMXN'] ?? expense['amount_mxn'] ?? '0').toString(),
          ) ??
          0;
      return sum + amount;
    });

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reporte de gastos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registros: ${_expenses.length}'),
            const SizedBox(height: 8),
            Text('Total registrado: \$${total.toStringAsFixed(2)} MXN'),
            const SizedBox(height: 8),
            Text(
              'Te deben: \$${(_balance?['theyOwe'] as num? ?? 0).toStringAsFixed(2)} MXN',
            ),
            Text(
              'Tú debes: \$${(_balance?['iOwe'] as num? ?? 0).toStringAsFixed(2)} MXN',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myUserId = authService.currentUser?.id;

    final iOwe = _balance?['iOwe'] as num? ?? 0.0;
    final theyOwe = _balance?['theyOwe'] as num? ?? 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            const Text(
              'CoParenting',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1C30),
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isBalanceVisible ? Icons.visibility : Icons.visibility_off,
              color: const Color(0xFF424754),
            ),
            onPressed: () {
              setState(() {
                _isBalanceVisible = !_isBalanceVisible;
              });
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => showFeatureSnackBar(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF213145),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ESTADO DE CUENTA',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF8EABC8),
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Balance del Mes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Te deben',
                                _isBalanceVisible
                                    ? theyOwe.toStringAsFixed(2)
                                    : '***',
                                const Color(0xFF6CF8BB),
                                Icons.arrow_downward,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Tú debes',
                                _isBalanceVisible
                                    ? iOwe.toStringAsFixed(2)
                                    : '***',
                                const Color(0xFFFF8A80),
                                Icons.arrow_upward,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _loadExpenses,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: Color(0xFF8EABC8),
                                  ),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                child: const Text(
                                  'Consultar Balance',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _showReportsDialog(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF6CF8BB),
                                  foregroundColor: const Color(0xFF0B1C30),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'Ver Reportes',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gastos Recientes',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_expenses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(
                              child: Text(
                                'No hay gastos registrados aún',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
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
                            expense['description'] ?? 'Gasto',
                            isMine ? 'Tú pagaste' : 'Otro pagó',
                            '\$${amount.toStringAsFixed(2)}',
                            Icons.receipt,
                            isMine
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
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        backgroundColor: theme.colorScheme.primary,
        icon: const Icon(Icons.receipt_long, color: Colors.white),
        label: const Text(
          'Registrar Gasto',
          style: TextStyle(color: Colors.white),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(trendIcon, size: 14, color: amountColor),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  color: amountColor.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseItem(
    BuildContext context,
    String title,
    String subtitle,
    String amount,
    IconData icon,
    Color color, {
    String? evidenceFileId,
    String? evidenceFileName,
  }) {
    final bool isMine = subtitle.startsWith('Tú');
    final String statusLabel = isMine ? 'Pagado' : 'Pendiente';
    final Color statusColor = isMine
        ? const Color(0xFF16A34A)
        : const Color(0xFFEA580C);
    final Color statusBg = isMine
        ? const Color(0xFFDCFCE7)
        : const Color(0xFFFFF7ED);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE8EBF4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: evidenceFileId == null
            ? null
            : () async {
                final familyId = familyService.familyId;
                if (familyId == null) return;
                final result = await openFamilyFileSecurely(
                  familyId: familyId,
                  fileId: evidenceFileId,
                  filename: evidenceFileName ?? 'comprobante',
                );
                if (!result.success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        result.errorMessage ??
                            'No se pudo abrir el comprobante',
                      ),
                    ),
                  );
                }
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Color(0xFF0B1C30),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF424754),
                          ),
                        ),
                        if (evidenceFileId != null) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.attach_file,
                            size: 12,
                            color: Color(0xFF0058BE),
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
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0B1C30),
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
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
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
}

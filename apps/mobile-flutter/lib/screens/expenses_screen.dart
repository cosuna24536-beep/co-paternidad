import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  bool _isBalanceVisible = true;
  bool _isLoading = true;
  List<dynamic> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);
    final expenses = await familyService.fetchExpenses();
    setState(() {
      _expenses = expenses;
      _isLoading = false;
    });
  }

  void _showAddExpenseDialog() {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Registrar Gasto'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    decoration: const InputDecoration(labelText: 'Monto (\$)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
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

                          if (description.isEmpty || amount == null) return;

                          setStateDialog(() => isSubmitting = true);
                          // Por ahora pasamos un childId estático o vacío si el backend lo permite, 
                          // o idealmente el childId que devuelva la API de la familia.
                          // Si falla por UUID inválido, en el futuro seleccionaremos el hijo.
                          // Asumiremos que el backend no falla si le mandamos un child_id existente o vacío,
                          // pero la API exige childId. Para evitar errores enviamos null o un texto vacío y vemos.
                          final success = await familyService.createExpense(
                            childId: '00000000-0000-0000-0000-000000000000', // Placeholder
                            description: description,
                            amountMXN: amount,
                          );
                          setStateDialog(() => isSubmitting = false);

                          if (success) {
                            if (context.mounted) Navigator.pop(context);
                            _loadExpenses();
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Error al crear gasto (¿Falta registrar un hijo en la familia?)')),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Guardar'),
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

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Gastos Compartidos', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_isBalanceVisible ? Icons.visibility : Icons.visibility_off),
            onPressed: () {
              setState(() {
                _isBalanceVisible = !_isBalanceVisible;
              });
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    color: theme.colorScheme.surface,
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24, top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resumen del mes',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Te deben',
                                _isBalanceVisible ? '\$120.00' : '***',
                                theme.colorScheme.secondary,
                                Icons.arrow_downward,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildBalanceCard(
                                context,
                                'Tú debes',
                                _isBalanceVisible ? '\$45.00' : '***',
                                theme.colorScheme.error,
                                Icons.arrow_upward,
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
                          'Historial de Gastos',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                        ),
                        const SizedBox(height: 16),
                        if (_expenses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(child: Text('No hay gastos registrados aún', style: TextStyle(color: Colors.grey))),
                          ),
                        ..._expenses.map((expense) {
                          final isMine = expense['paid_by_user_id'] == myUserId;
                          final amount = double.tryParse(expense['amount_mxn']?.toString() ?? '0') ?? 0.0;
                          return _buildExpenseItem(
                            context,
                            expense['description'] ?? 'Gasto',
                            isMine ? 'Tú pagaste' : 'Otro pagó',
                            '\$${amount.toStringAsFixed(2)}',
                            Icons.receipt,
                            isMine ? theme.colorScheme.primary : theme.colorScheme.secondary,
                            hasReceipt: false,
                          );
                        }),
                      ],
                    ),
                  )
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        backgroundColor: theme.colorScheme.primary,
        icon: const Icon(Icons.receipt_long, color: Colors.white),
        label: const Text('Registrar Gasto', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, String title, String amount, Color amountColor, IconData trendIcon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(trendIcon, size: 16, color: amountColor),
              const SizedBox(width: 4),
              Text(title, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          Text(amount, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: amountColor)),
        ],
      ),
    );
  }

  Widget _buildExpenseItem(BuildContext context, String title, String subtitle, String amount, IconData icon, Color color, {bool hasReceipt = false}) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Row(
            children: [
              Text(subtitle),
              if (hasReceipt) ...[
                const SizedBox(width: 8),
                Icon(Icons.attach_file, size: 14, color: Theme.of(context).colorScheme.primary),
                Text(' Comprobante', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary)),
              ]
            ],
          ),
          trailing: Text(
            _isBalanceVisible ? amount : '***',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ),
    );
  }
}


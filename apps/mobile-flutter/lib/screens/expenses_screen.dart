import 'package:flutter/material.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  bool _isBalanceVisible = true; // Funcionalidad de Balance Discreto

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Cabecera de Balances (Balance Discreto)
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
            // Historial con Comprobantes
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
                  _buildExpenseItem(context, 'Zapatos escolares', 'Tú pagaste', '\$60.00', Icons.shopping_bag, theme.colorScheme.primary, hasReceipt: true),
                  _buildExpenseItem(context, 'Pediatra', 'Ana pagó', '\$90.00', Icons.medical_services, theme.colorScheme.secondary, hasReceipt: true),
                  _buildExpenseItem(context, 'Material de arte', 'Tú pagaste', '\$15.00', Icons.brush, theme.colorScheme.tertiary, hasReceipt: false),
                  _buildExpenseItem(context, 'Suscripción Netflix', 'Ana pagó', '\$12.00', Icons.tv, theme.colorScheme.error, hasReceipt: false),
                ],
              ),
            )
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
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

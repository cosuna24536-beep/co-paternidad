import 'package:flutter/material.dart';

class MedicalRecordScreen extends StatelessWidget {
  const MedicalRecordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expediente Médico', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSectionTitle(context, 'Alergias'),
          _buildInfoCard(context, Icons.warning_amber_rounded, 'Penicilina', 'Diagnosticado en 2018', theme.colorScheme.error),
          _buildInfoCard(context, Icons.eco, 'Polvo y Ácaros', 'Alergia estacional', Colors.orange),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Cartilla de Vacunación'),
          _buildInfoCard(context, Icons.vaccines, 'DPT (Refuerzo)', 'Aplicada: 10/05/2025', theme.colorScheme.primary),
          _buildInfoCard(context, Icons.vaccines, 'Influenza', 'Pendiente para Octubre 2026', Colors.grey),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Recetas Recientes'),
          _buildInfoCard(context, Icons.receipt_long, 'Paracetamol 500mg', 'Dr. Gómez - 12/06/2026', theme.colorScheme.secondary),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, IconData icon, String title, String subtitle, Color color) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {},
      ),
    );
  }
}

import 'package:flutter/material.dart';

class LegalDocumentsScreen extends StatelessWidget {
  const LegalDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documentos Legales', style: TextStyle(fontWeight: FontWeight.bold)),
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
          _buildSectionTitle(context, 'Identificaciones'),
          _buildInfoCard(context, Icons.badge, 'Pasaporte de Mateo', 'Vence: 14/08/2028', theme.colorScheme.primary),
          _buildInfoCard(context, Icons.description, 'Acta de Nacimiento', 'Copia certificada subida', theme.colorScheme.secondary),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Seguros'),
          _buildInfoCard(context, Icons.health_and_safety, 'Seguro de Gastos Médicos', 'Póliza: 987654321', theme.colorScheme.tertiary),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Acuerdos'),
          _buildInfoCard(context, Icons.gavel, 'Convenio de CoParenting MX', 'Firmado: 10/01/2024', Colors.grey),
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
        trailing: const Icon(Icons.file_open_outlined, color: Colors.grey),
        onTap: () {},
      ),
    );
  }
}

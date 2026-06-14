import 'package:flutter/material.dart';

class SchoolScreen extends StatelessWidget {
  const SchoolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Escuela', style: TextStyle(fontWeight: FontWeight.bold)),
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
          _buildSectionTitle(context, 'Circulares y Avisos'),
          _buildInfoCard(context, Icons.campaign, 'Kermesse Escolar', 'Viernes 20 de Junio, 10:00 AM', theme.colorScheme.secondary),
          _buildInfoCard(context, Icons.article, 'Lista de Útiles 2026-2027', 'Descargar PDF adjunto', theme.colorScheme.primary),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Calificaciones'),
          _buildInfoCard(context, Icons.grading, 'Boleta del 3er Bimestre', 'Promedio General: 9.2', theme.colorScheme.tertiary),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Pagos Escolares'),
          _buildInfoCard(context, Icons.receipt, 'Colegiatura Junio', 'Pagada el 05/06/2026', Colors.green),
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
        trailing: const Icon(Icons.download_outlined, color: Colors.grey),
        onTap: () {},
      ),
    );
  }
}

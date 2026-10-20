import 'package:flutter/material.dart';

import 'diary_screen.dart';
import 'legal_documents_screen.dart';
import 'medical_record_screen.dart';
import 'school_screen.dart';

class VaultScreen extends StatelessWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Centro Familiar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, bottomInset > 0 ? bottomInset + 32 : 32),
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        children: [
          _buildVaultCard(
            context,
            Icons.medical_services,
            'Registros médicos',
            'Vacunas, recetas y seguimiento clínico',
            theme.colorScheme.primary,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MedicalRecordScreen(),
                ),
              );
            },
          ),
          _buildVaultCard(
            context,
            Icons.school,
            'Control escolar',
            'Avisos, pagos y seguimiento academico',
            theme.colorScheme.secondary,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SchoolScreen()),
              );
            },
          ),
          _buildVaultCard(
            context,
            Icons.insert_drive_file,
            'Documentos legales',
            'Fechas, referencias y control documental',
            theme.colorScheme.tertiary,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LegalDocumentsScreen(),
                ),
              );
            },
          ),
          _buildVaultCard(
            context,
            Icons.photo_library,
            'Diario familiar',
            'Fotos, videos y recuerdos compartidos',
            Colors.purple,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DiaryScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVaultCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback? onTap,
  ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: InkWell(
        onTap: onTap ?? () {},
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

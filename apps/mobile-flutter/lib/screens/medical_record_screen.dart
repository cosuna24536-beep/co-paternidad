import 'package:flutter/material.dart';

class _ComingSoonScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;

  const _ComingSoonScreen({
    required this.title,
    required this.icon,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 24),
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(
                description,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 15, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.schedule, size: 16, color: Colors.blue.shade400),
                    const SizedBox(width: 8),
                    Text('Próximamente', style: TextStyle(color: Colors.blue.shade600, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MedicalRecordScreen extends StatelessWidget {
  const MedicalRecordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _ComingSoonScreen(
      title: 'Expediente Médico',
      icon: Icons.medical_services_outlined,
      description: 'Aquí podrás registrar alergias, vacunas, recetas y citas médicas de tu hijo/a compartidas con el co-padre/madre.',
    );
  }
}

class SchoolScreen extends StatelessWidget {
  const SchoolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _ComingSoonScreen(
      title: 'Escuela',
      icon: Icons.school_outlined,
      description: 'Aquí podrás compartir circulares, calificaciones y pagos escolares con el co-padre/madre.',
    );
  }
}

class LegalDocumentsScreen extends StatelessWidget {
  const LegalDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _ComingSoonScreen(
      title: 'Documentos Legales',
      icon: Icons.gavel_outlined,
      description: 'Aquí podrán subir y compartir documentos legales como actas de nacimiento, convenios y seguros de manera segura.',
    );
  }
}

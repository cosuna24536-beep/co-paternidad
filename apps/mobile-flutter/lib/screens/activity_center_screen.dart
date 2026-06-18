import 'package:flutter/material.dart';

import '../services/family_service.dart';

class ActivityCenterScreen extends StatefulWidget {
  const ActivityCenterScreen({super.key});

  @override
  State<ActivityCenterScreen> createState() => _ActivityCenterScreenState();
}

class _ActivityCenterScreenState extends State<ActivityCenterScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final items = await familyService.fetchActivity();
    if (!mounted) return;
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return 'Reciente';
    try {
      final d = DateTime.parse(raw).toLocal();
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} $hh:$mm';
    } catch (_) {
      return raw;
    }
  }

  ({IconData icon, Color color, String title, String body}) _describe(
    Map<String, dynamic> item,
  ) {
    final action = item['action'] as String? ?? '';
    final actor = item['actorName'] as String? ?? 'Miembro';
    final metadata = item['metadata'] as Map<String, dynamic>? ?? {};

    switch (action) {
      case 'expense.created':
        return (
          icon: Icons.receipt_long,
          color: const Color(0xFF0E5CC9),
          title: 'Nuevo gasto',
          body: '$actor registró un gasto familiar.',
        );
      case 'event.created':
        return (
          icon: Icons.event_available,
          color: const Color(0xFF825100),
          title: 'Nuevo evento',
          body: '$actor agendó una actividad en el calendario.',
        );
      case 'invite.created':
        return (
          icon: Icons.person_add_alt_1,
          color: const Color(0xFF006C49),
          title: 'Invitación creada',
          body: '$actor generó un código para unir a otro adulto.',
        );
      case 'invite.accepted':
        return (
          icon: Icons.handshake,
          color: const Color(0xFF006C49),
          title: 'Invitación aceptada',
          body: '$actor se unió a la familia.',
        );
      case 'child.created':
        return (
          icon: Icons.child_care,
          color: const Color(0xFF7C3AED),
          title: 'Perfil infantil agregado',
          body: '$actor añadió un nuevo hijo/a.',
        );
      case 'medical.record.created':
        return (
          icon: Icons.medical_information,
          color: const Color(0xFFB3261E),
          title: 'Registro médico',
          body: '${metadata['title'] ?? 'Nuevo registro'} guardado por $actor.',
        );
      case 'medical.vaccine.created':
        return (
          icon: Icons.vaccines,
          color: const Color(0xFFB3261E),
          title: 'Vacuna registrada',
          body: '${metadata['vaccineName'] ?? 'Vacuna'} añadida por $actor.',
        );
      case 'medical.allergy.created':
        return (
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFB3261E),
          title: 'Alergia registrada',
          body: '${metadata['name'] ?? 'Alergia'} añadida por $actor.',
        );
      case 'school.item.created':
        return (
          icon: Icons.school,
          color: const Color(0xFF0E5CC9),
          title: 'Aviso escolar',
          body: '${metadata['title'] ?? 'Nuevo aviso'} registrado por $actor.',
        );
      case 'school.item.status_updated':
        return (
          icon: Icons.task_alt,
          color: const Color(0xFF0E5CC9),
          title: 'Estado escolar actualizado',
          body:
              '$actor cambió el estado a ${metadata['status'] ?? 'actualizado'}.',
        );
      case 'legal.document.created':
        return (
          icon: Icons.gavel,
          color: const Color(0xFF7C3AED),
          title: 'Registro legal',
          body: '${metadata['title'] ?? 'Documento'} registrado por $actor.',
        );
      case 'file.uploaded':
        return (
          icon: Icons.attach_file,
          color: const Color(0xFF0058BE),
          title: 'Archivo cargado',
          body: '$actor subió un archivo familiar.',
        );
      default:
        return (
          icon: Icons.notifications,
          color: const Color(0xFF546274),
          title: 'Actividad familiar',
          body: '$actor realizó una acción en la familia.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Actividad familiar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 60,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sin actividad todavía',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cuando alguien cree gastos, eventos, registros o invitaciones, aparecerán aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final desc = _describe(item);
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE8EBF4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: desc.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(desc.icon, color: desc.color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                desc.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0B1C30),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                desc.body,
                                style: const TextStyle(
                                  color: Color(0xFF546274),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _formatDate(item['createdAt'] as String?),
                                style: const TextStyle(
                                  color: Color(0xFF8A96A8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}

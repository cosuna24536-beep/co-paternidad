import 'package:flutter/material.dart';
import '../services/family_attachment_picker.dart';
import '../services/family_file_opener.dart';
import '../services/family_service.dart';
import '../widgets/app_feedback.dart';
import 'calendar_screen.dart';
import 'legal_documents_screen.dart';

class MedicalRecordScreen extends StatefulWidget {
  const MedicalRecordScreen({super.key});

  @override
  State<MedicalRecordScreen> createState() => _MedicalRecordScreenState();
}

class _MedicalRecordScreenState extends State<MedicalRecordScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _noFamily = false;
  bool _noChild = false;

  String? _selectedChildId;

  List<Map<String, dynamic>> _children = [];

  List<dynamic> _allergies = [];
  List<dynamic> _vaccines = [];
  List<dynamic> _records = [];

  static const _severityLabels = {
    'leve': ('Leve', Colors.green),
    'moderada': ('Moderada', Colors.orange),
    'grave': ('Grave', Colors.red),
  };

  static const _recordTypeIcons = {
    'receta': (Icons.receipt_long, Colors.blue),
    'cita': (Icons.event, Colors.purple),
    'diagnostico': (Icons.local_hospital, Colors.red),
    'otro': (Icons.folder_open, Colors.grey),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _init();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (familyService.familyId == null) {
      setState(() {
        _noFamily = true;
        _isLoading = false;
      });
      return;
    }
    final children = await familyService.fetchChildren();
    if (children.isEmpty) {
      setState(() {
        _noChild = true;
        _isLoading = false;
      });
      return;
    }
    setState(() {
      _children = children;
      _selectedChildId = children[0]['id'] as String;
    });
    await _loadMedical();
  }

  Future<void> _loadMedical() async {
    if (_selectedChildId == null) return;
    setState(() => _isLoading = true);
    final data = await familyService.fetchMedical(_selectedChildId!);
    setState(() {
      _allergies = data?['allergies'] as List? ?? [];
      _vaccines = data?['vaccines'] as List? ?? [];
      _records = data?['records'] as List? ?? [];
      _isLoading = false;
    });
  }

  // ── Helpers de fecha ────────────────────────────────────────────────────────
  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    try {
      final d = DateTime.parse(raw);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return raw;
    }
  }

  String _todayIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  // ── Diálogo genérico ─────────────────────────────────────────────────────────
  Future<void> _showAddAllergyDialog() async {
    final nameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String severity = 'leve';

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Añadir Alergia'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la alergia *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: severity,
                decoration: const InputDecoration(
                  labelText: 'Severidad',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'leve', child: Text('Leve')),
                  DropdownMenuItem(value: 'moderada', child: Text('Moderada')),
                  DropdownMenuItem(value: 'grave', child: Text('Grave')),
                ],
                onChanged: (v) => setS(() => severity = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ok = await familyService.addAllergy(
                  _selectedChildId!,
                  name: nameCtrl.text.trim(),
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                  severity: severity,
                );
                if (c.mounted) Navigator.pop(c);
                if (ok) await _loadMedical();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddVaccineDialog() async {
    final nameCtrl = TextEditingController();
    final appliedCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Añadir Vacuna'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la vacuna *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: appliedCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fecha aplicada (AAAA-MM-DD)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.datetime,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nextCtrl,
                decoration: const InputDecoration(
                  labelText: 'Próxima dosis (AAAA-MM-DD)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.datetime,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ok = await familyService.addVaccine(
                _selectedChildId!,
                vaccineName: nameCtrl.text.trim(),
                appliedDate: appliedCtrl.text.trim().isEmpty
                    ? null
                    : appliedCtrl.text.trim(),
                nextDoseDate: nextCtrl.text.trim().isEmpty
                    ? null
                    : nextCtrl.text.trim(),
                notes: notesCtrl.text.trim().isEmpty
                    ? null
                    : notesCtrl.text.trim(),
              );
              if (c.mounted) Navigator.pop(c);
              if (ok) await _loadMedical();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRecordDialog() async {
    final titleCtrl = TextEditingController();
    final doctorCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String recordType = 'cita';
    FamilyAttachment? attachment;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Añadir Registro'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: recordType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cita', child: Text('Cita médica')),
                    DropdownMenuItem(value: 'receta', child: Text('Receta')),
                    DropdownMenuItem(
                      value: 'diagnostico',
                      child: Text('Diagnóstico'),
                    ),
                    DropdownMenuItem(value: 'otro', child: Text('Otro')),
                  ],
                  onChanged: (v) => setS(() => recordType = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: doctorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Doctor/a (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await pickFamilyAttachment();
                    if (picked != null) {
                      setS(() => attachment = picked);
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    attachment == null
                        ? 'Adjuntar archivo'
                        : attachment!.filename,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                String? attachmentFileId;
                if (attachment != null) {
                  attachmentFileId = await familyService.uploadFamilyFile(
                    'docs',
                    attachment!.bytes,
                    attachment!.filename,
                    contentType: attachment!.contentType,
                  );
                  if (attachmentFileId == null) return;
                }
                final ok = await familyService.addMedicalRecord(
                  _selectedChildId!,
                  title: titleCtrl.text.trim(),
                  recordDate: _todayIso(),
                  recordType: recordType,
                  doctorName: doctorCtrl.text.trim().isEmpty
                      ? null
                      : doctorCtrl.text.trim(),
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                  attachmentFileId: attachmentFileId,
                );
                if (c.mounted) Navigator.pop(c);
                if (ok) await _loadMedical();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteEntry(String section, String entryId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar'),
        content: const Text(
          '¿Estás seguro de que deseas eliminar este registro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await familyService.deleteMedicalEntry(
        _selectedChildId!,
        section,
        entryId,
      );
      await _loadMedical();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_noFamily) {
      return _buildEmptyState(
        icon: Icons.family_restroom,
        title: 'Sin familia registrada',
        body:
            'Crea o únete a una familia en Ajustes de Familia para usar este módulo.',
      );
    }

    if (_noChild) {
      return _buildEmptyState(
        icon: Icons.child_care,
        title: 'Sin hijos registrados',
        body: 'Agrega a tu hijo/a para poder registrar su expediente médico.',
        actionLabel: 'Agregar hijo/a',
        onAction: _promptAddChild,
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 8),
            const Text(
              'CoParenting',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1C30),
                fontSize: 17,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0058BE),
          unselectedLabelColor: const Color(0xFF9AA0AE),
          indicatorColor: const Color(0xFF0058BE),
          tabs: const [
            Tab(
              icon: Icon(Icons.warning_amber_rounded, size: 18),
              text: 'Alergias',
            ),
            Tab(icon: Icon(Icons.vaccines, size: 18), text: 'Vacunas'),
            Tab(icon: Icon(Icons.receipt_long, size: 18), text: 'Registros'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => openActivityCenter(context),
          ),
          if (_children.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButton<String>(
                value: _selectedChildId,
                underline: const SizedBox.shrink(),
                icon: const Icon(Icons.arrow_drop_down),
                items: _children.map((c) {
                  return DropdownMenuItem<String>(
                    value: c['id'] as String,
                    child: Text(c['displayName'] as String? ?? 'Hijo/a'),
                  );
                }).toList(),
                onChanged: (id) async {
                  setState(() {
                    _selectedChildId = id;
                  });
                  await _loadMedical();
                },
              ),
            ),
        ],
      ),
      backgroundColor: const Color(0xFFF8F9FF),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStitchHeader(theme),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildAllergyTab(theme),
                      _buildVaccineTab(theme),
                      _buildRecordsTab(theme),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          switch (_tabController.index) {
            case 0:
              _showAddAllergyDialog();
            case 1:
              _showAddVaccineDialog();
            case 2:
              _showAddRecordDialog();
          }
        },
        backgroundColor: theme.colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildStitchHeader(ThemeData theme) {
    final child = _children.cast<Map<String, dynamic>>().where(
      (c) => c['id'] == _selectedChildId,
    );
    final childName = child.isEmpty
        ? 'Hijo/a'
        : child.first['displayName'] as String? ?? 'Hijo/a';
    final severeAllergies = _allergies.where((a) {
      final item = a as Map<String, dynamic>;
      return (item['severity'] as String?) == 'grave';
    }).length;
    final nextVaccines = _vaccines.where((v) {
      final item = v as Map<String, dynamic>;
      return (item['next_dose_date'] as String?)?.isNotEmpty == true;
    }).length;

    return Container(
      color: const Color(0xFFF8F9FF),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expediente medico',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Centraliza vacunas, alergias, contactos y registros de salud.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EBF4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.medical_information_outlined,
                        color: theme.colorScheme.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Información Vital',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            childName,
                            style: const TextStyle(
                              color: Color(0xFF424754),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_children.length > 1)
                      DropdownButton<String>(
                        value: _selectedChildId,
                        underline: const SizedBox.shrink(),
                        items: _children.map((c) {
                          return DropdownMenuItem<String>(
                            value: c['id'] as String,
                            child: Text(
                              c['displayName'] as String? ?? 'Hijo/a',
                            ),
                          );
                        }).toList(),
                        onChanged: (id) async {
                          setState(() => _selectedChildId = id);
                          await _loadMedical();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricChip(
                        label: 'Alergias graves',
                        value: severeAllergies.toString(),
                        color: const Color(0xFFBA1A1A),
                        bg: const Color(0xFFFFE9E9),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricChip(
                        label: 'Próximas dosis',
                        value: nextVaccines.toString(),
                        color: const Color(0xFF825100),
                        bg: const Color(0xFFFFF1D6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildQuickTile(
                  Icons.contacts_outlined,
                  'Contactos',
                  'Registros',
                  const Color(0xFF0058BE),
                  () => _tabController.animateTo(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickTile(
                  Icons.description_outlined,
                  'Legales',
                  'Registros',
                  const Color(0xFF006C49),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LegalDocumentsScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickTile(
                  Icons.event_available_outlined,
                  'Calendario',
                  'Citas',
                  const Color(0xFF825100),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CalendarScreen()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip({
    required String label,
    required String value,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTile(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8EBF4)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1C30),
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Color(0xFF727785)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllergyTab(ThemeData theme) {
    if (_allergies.isEmpty) {
      return _buildTabEmpty(
        'Sin alergias registradas',
        'Registra alergias conocidas para mantener al co-padre/madre informado/a.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _allergies.length,
      itemBuilder: (_, i) {
        final a = _allergies[i] as Map<String, dynamic>;
        final sev = a['severity'] as String? ?? 'leve';
        final (label, color) = _severityLabels[sev] ?? ('Leve', Colors.green);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(Icons.warning_amber_rounded, color: color),
            ),
            title: Text(
              a['name'] as String? ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((a['notes'] as String?)?.isNotEmpty == true)
                  Text(a['notes'] as String),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () => _deleteEntry('allergies', a['id'] as String),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVaccineTab(ThemeData theme) {
    if (_vaccines.isEmpty) {
      return _buildTabEmpty(
        'Sin vacunas registradas',
        'Lleva el registro de la cartilla de vacunación de tu hijo/a.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _vaccines.length,
      itemBuilder: (_, i) {
        final v = _vaccines[i] as Map<String, dynamic>;
        final applied = _formatDate(v['applied_date'] as String?);
        final next = _formatDate(v['next_dose_date'] as String?);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Icon(Icons.vaccines, color: theme.colorScheme.primary),
            ),
            title: Text(
              v['vaccine_name'] as String? ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                if (applied != '—')
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 14,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Aplicada: $applied',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                if (next != '—')
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        size: 14,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Próxima: $next',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                if ((v['notes'] as String?)?.isNotEmpty == true)
                  Text(
                    v['notes'] as String,
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () => _deleteEntry('vaccines', v['id'] as String),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecordsTab(ThemeData theme) {
    if (_records.isEmpty) {
      return _buildTabEmpty(
        'Sin registros médicos',
        'Agrega citas, recetas o diagnósticos para compartirlos con el co-padre/madre.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _records.length,
      itemBuilder: (_, i) {
        final r = _records[i] as Map<String, dynamic>;
        final type = r['record_type'] as String? ?? 'otro';
        final (icon, color) =
            _recordTypeIcons[type] ?? (Icons.folder_open, Colors.grey);
        final date = _formatDate(r['record_date'] as String?);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, color: color),
            ),
            title: Text(
              r['title'] as String? ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 13,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(date, style: const TextStyle(fontSize: 12)),
                  ],
                ),
                if ((r['doctor_name'] as String?)?.isNotEmpty == true)
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 13,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        r['doctor_name'] as String,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                if ((r['description'] as String?)?.isNotEmpty == true)
                  Text(
                    r['description'] as String,
                    style: const TextStyle(fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if ((r['attachment_file_name'] ?? r['attachmentFileName']) !=
                    null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.attach_file,
                          size: 13,
                          color: Color(0xFF0058BE),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            (r['attachment_file_name'] ??
                                    r['attachmentFileName'])
                                .toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0058BE),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () => _deleteEntry('records', r['id'] as String),
            ),
            onTap: () async {
              final fileId = r['attachment_file_id'] ?? r['attachmentFileId'];
              if (fileId == null || familyService.familyId == null) return;
              final messenger = ScaffoldMessenger.of(context);
              final result = await openFamilyFileSecurely(
                familyId: familyService.familyId!,
                fileId: fileId as String,
                filename:
                    (r['attachment_file_name'] ??
                            r['attachmentFileName'] ??
                            r['title'] ??
                            'adjunto')
                        .toString(),
              );
              if (!result.success) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      result.errorMessage ?? 'No se pudo abrir el adjunto.',
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildTabEmpty(String title, String body) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Toca + para añadir',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Scaffold _buildEmptyState({
    required IconData icon,
    required String title,
    required String body,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 8),
            const Text(
              'CoParenting',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1C30),
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: TextStyle(color: Colors.grey.shade500),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add),
                  label: Text(actionLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _promptAddChild() async {
    final nameCtrl = TextEditingController();
    final birthCtrl = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar hijo/a'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: birthCtrl,
              decoration: const InputDecoration(
                labelText: 'Fecha de nacimiento (AAAA-MM-DD, opcional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final id = await familyService.createChild(
                nameCtrl.text.trim(),
                birthDate: birthCtrl.text.trim().isEmpty
                    ? null
                    : birthCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx, id != null);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (added == true) {
      setState(() {
        _noChild = false;
        _isLoading = true;
      });
      await _init();
    }
  }
}

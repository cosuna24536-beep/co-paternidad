import '../widgets/app_illustration.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_motion.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/expediente.dart';
import '../services/family_attachment_picker.dart';
import '../services/family_file_opener.dart';
import '../services/family_service.dart';
import '../widgets/app_feedback.dart';
import '../models/number_input.dart';
import '../widgets/child_form_sheet.dart';
import '../widgets/optional_date_field.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/expediente_widgets.dart';
import '../widgets/shimmer_loader.dart';
import 'settings_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/option_choice.dart';
import '../widgets/app_notice.dart';
import '../widgets/child_filter_bar.dart';

class MedicalRecordScreen extends StatefulWidget {
  final String? initialChildId;

  const MedicalRecordScreen({super.key, this.initialChildId});

  @override
  State<MedicalRecordScreen> createState() => _MedicalRecordScreenState();
}

class _MedicalRecordScreenState extends State<MedicalRecordScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _noFamily = false;
  bool _noChild = false;
  Timer? _autoRefreshTimer;

  String? _selectedChildId;

  List<Map<String, dynamic>> _children = [];

  List<dynamic> _allergies = [];
  List<dynamic> _vaccines = [];
  List<dynamic> _records = [];
  List<dynamic> _growth = [];
  List<dynamic> _posts = [];

  static const _severityLabels = {
    'leve': ('Leve', Colors.green),
    'moderada': ('Moderada', Colors.orange),
    'grave': ('Grave', Colors.red),
  };

  static const _recordTypeIcons = {
    'receta': (PhosphorIconsRegular.receipt, Colors.blue),
    'cita': (PhosphorIconsRegular.calendar, Colors.purple),
    'diagnostico': (PhosphorIconsRegular.firstAid, Colors.red),
    'otro': (PhosphorIconsRegular.folderOpen, Colors.grey),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _init();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _silentReloadMedical();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _silentReloadMedical() async {
    if (_selectedChildId == null) return;
    try {
      final data = await familyService.fetchMedical(_selectedChildId!);
      if (!mounted) return;
      setState(() {
        _allergies = data?['allergies'] as List? ?? [];
        _vaccines = data?['vaccines'] as List? ?? [];
        _records = data?['records'] as List? ?? [];
        _growth = data?['growth'] as List? ?? [];
      });
    } catch (_) {}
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
    final preferredId = widget.initialChildId;
    final matched = preferredId != null
        ? children.where((c) => c['id']?.toString() == preferredId).toList()
        : const <Map<String, dynamic>>[];
    setState(() {
      _children = children;
      _selectedChildId =
          (matched.isNotEmpty ? matched.first['id'] : children[0]['id'])
              as String;
    });
    await _loadMedical();
  }

  Future<void> _loadMedical() async {
    if (_selectedChildId == null) return;
    setState(() => _isLoading = true);
    final results = await Future.wait([
      familyService.fetchMedical(_selectedChildId!),
      familyService.fetchDiary(),
    ]);
    final data = results[0] as Map<String, dynamic>?;
    if (!mounted) return;
    setState(() {
      _posts = results[1] as List<dynamic>;
      _allergies = data?['allergies'] as List? ?? [];
      _vaccines = data?['vaccines'] as List? ?? [];
      _records = data?['records'] as List? ?? [];
      _growth = data?['growth'] as List? ?? [];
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
              OptionChoice<String>(
                label: 'Severidad',
                value: severity,
                options: const [
                  OptionChoiceItem('leve', 'Leve'),
                  OptionChoiceItem('moderada', 'Moderada'),
                  OptionChoiceItem('grave', 'Grave'),
                ],
                onChanged: (v) => setS(() => severity = v),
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
    final notesCtrl = TextEditingController();
    DateTime? applied;
    DateTime? next;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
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
                OptionalDateField(
                  label: 'Fecha aplicada',
                  value: applied,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                  onChanged: (d) => setS(() => applied = d),
                ),
                const SizedBox(height: 12),
                OptionalDateField(
                  label: 'Próxima dosis',
                  value: next,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                  onChanged: (d) => setS(() => next = d),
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
                  appliedDate: applied == null ? null : formatYmd(applied!),
                  nextDoseDate: next == null ? null : formatYmd(next!),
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
                OptionChoice<String>(
                  label: 'Tipo',
                  value: recordType,
                  options: const [
                    OptionChoiceItem('cita', 'Cita médica'),
                    OptionChoiceItem('receta', 'Receta'),
                    OptionChoiceItem('diagnostico', 'Diagnóstico'),
                    OptionChoiceItem('otro', 'Otro'),
                  ],
                  onChanged: (v) => setS(() => recordType = v),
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
                  icon: const Icon(PhosphorIconsRegular.paperclip),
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
      HapticFeedback.mediumImpact();
      await familyService.deleteMedicalEntry(
        _selectedChildId!,
        section,
        entryId,
      );
      await _loadMedical();
    }
  }

  Future<void> _showAddGrowthDialog() async {
    final heightCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    final headCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String measurementDate = _todayIso();

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Registrar Crecimiento'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: c,
                      initialDate: DateTime.parse(measurementDate),
                      firstDate: DateTime(2015),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (d != null) {
                      setS(() {
                        measurementDate =
                            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha de Medición',
                      suffixIcon: Icon(PhosphorIconsRegular.calendar, size: 18),
                    ),
                    child: Text(_formatDate(measurementDate)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: heightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Estatura (cm)',
                          hintText: 'Ej. 92.5',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Peso (kg)',
                          hintText: 'Ej. 14.2',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: headCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Perímetro Cefálico (cm, opcional)',
                    hintText: 'Ej. 48.0',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notas adicionales (opcional)',
                    hintText: 'Ej. Revisión anual de pediatra',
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
            FilledButton(
              onPressed: () async {
                NumberParse? bad;
                double? read(TextEditingController ctrl, String example) {
                  if (ctrl.text.trim().isEmpty) return null;
                  final r = parseMeasureInput(ctrl.text, example: example);
                  if (!r.ok) bad ??= r;
                  return r.value;
                }

                final height = read(heightCtrl, '92.5');
                final weight = read(weightCtrl, '14.2');
                final head = read(headCtrl, '48.0');
                if (bad != null) {
                  showAppToast(c, bad!.error!);
                  return;
                }

                if (height == null && weight == null) {
                  showAppToast(c, 'Ingresa al menos estatura o peso');
                  return;
                }

                Navigator.pop(c);
                final ok = await familyService.addChildGrowthMetric(
                  _selectedChildId!,
                  measurementDate: measurementDate,
                  heightCm: height,
                  weightKg: weight,
                  headCircumferenceCm: head,
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                );
                if (ok) {
                  await _loadMedical();
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmergencyMedicalCard() {
    final selectedChild = _children.firstWhere(
      (c) => c['id'] == _selectedChildId,
      orElse: () => {'name': 'Mateo'},
    );
    final childName = selectedChild['name'] ?? 'Mateo';

    showModalBottomSheet(
      sheetAnimationStyle: AppMotion.sheetStyle(context),
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).padding.bottom;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.r32),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            bottomInset > 0 ? bottomInset + 16 : 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.outlineDark
                        : AppTheme.outlineLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.siren,
                      color: AppTheme.errorColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ficha de Emergencia — $childName',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white
                                : AppTheme.onSurfaceLight,
                          ),
                        ),
                        Text(
                          'Resumen pediátrico para escuelas y médicos',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              (isDark
                                      ? AppTheme.tertiaryDark
                                      : AppTheme.tertiaryLight)
                                  .withValues(alpha: 0.12),
                          border: Border.all(
                            color:
                                (isDark
                                        ? AppTheme.tertiaryDark
                                        : AppTheme.tertiaryLight)
                                    .withValues(alpha: 0.35),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.warning,
                                  size: 18,
                                  color: isDark
                                      ? AppTheme.tertiaryDark
                                      : AppTheme.tertiaryLight,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Alergias Conocidas',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_allergies.isEmpty)
                              Text(
                                'Sin alergias registradas actualmente.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                              )
                            else
                              ..._allergies.map(
                                (a) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '• ${a['name']} (${a['severity']?.toString().toUpperCase() ?? 'LEVE'}) ${a['notes'] != null ? "- ${a['notes']}" : ""}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              (isDark
                                      ? AppTheme.secondaryDark
                                      : AppTheme.secondaryLight)
                                  .withValues(alpha: 0.12),
                          border: Border.all(
                            color:
                                (isDark
                                        ? AppTheme.secondaryDark
                                        : AppTheme.secondaryLight)
                                    .withValues(alpha: 0.35),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.syringe,
                                  size: 18,
                                  color: isDark
                                      ? AppTheme.secondaryDark
                                      : AppTheme.secondaryLight,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Historial de Vacunación',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_vaccines.isEmpty)
                              Text(
                                'Sin vacunas registradas.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                              )
                            else
                              ..._vaccines.map((v) {
                                final rawName = v['vaccine_name'] ?? v['name'];
                                final vName =
                                    (rawName != null &&
                                        rawName.toString() != 'null' &&
                                        rawName.toString().trim().isNotEmpty)
                                    ? rawName.toString().trim()
                                    : 'Esquema Básico';
                                final dateVal = _formatDate(
                                  v['applied_date'] ?? v['administeredDate'],
                                );
                                final dateInfo = dateVal != '—'
                                    ? ' ($dateVal)'
                                    : '';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '✓ $vName$dateInfo',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppTheme.backgroundDark
                              : AppTheme.backgroundLight,
                          border: Border.all(
                            color: isDark
                                ? AppTheme.outlineDark
                                : AppTheme.outlineLight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Contactos Familiares Registrados:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: isDark
                                    ? AppTheme.onSurfaceDark
                                    : AppTheme.onSurfaceLight,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Familia vinculada en CoParenting MX. Registros médicos compartidos para consulta y apoyo del cuidado familiar.',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
                label: const Text('Compartir Ficha con Pediatra / Escuela'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark
                      ? AppTheme.primaryDark
                      : AppTheme.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final text = StringBuffer();
                  text.writeln('📋 FICHA MÉDICA DE EMERGENCIA');
                  text.writeln('Paciente: $childName');
                  text.writeln('Fecha de reporte: ${_todayIso()}');
                  text.writeln('\n🚨 ALERGIAS:');
                  if (_allergies.isEmpty) {
                    text.writeln('Ninguna registrada.');
                  } else {
                    for (final a in _allergies) {
                      text.writeln(
                        '• ${a['name']} [${a['severity']?.toString().toUpperCase()}] ${a['notes'] ?? ""}',
                      );
                    }
                  }
                  text.writeln('\n💉 VACUNAS RECIENTES:');
                  if (_vaccines.isEmpty) {
                    text.writeln('Ninguna registrada.');
                  } else {
                    for (final v in _vaccines) {
                      final rawName = v['vaccine_name'] ?? v['name'];
                      final vName =
                          (rawName != null &&
                              rawName.toString() != 'null' &&
                              rawName.toString().trim().isNotEmpty)
                          ? rawName.toString().trim()
                          : 'Esquema Básico';
                      final dateVal = _formatDate(
                        v['applied_date'] ?? v['administeredDate'],
                      );
                      final dateInfo = dateVal != '—'
                          ? ' (Fecha: $dateVal)'
                          : '';
                      text.writeln('• $vName$dateInfo');
                    }
                  }
                  text.writeln(
                    '\nGenerado de forma segura desde CoParenting MX.',
                  );
                  // ignore: deprecated_member_use
                  Share.share(
                    text.toString(),
                    subject: 'Ficha Médica de Emergencia - $childName',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    if (_noFamily) {
      return _buildEmptyState(
        icon: PhosphorIconsRegular.usersThree,
        title: 'Sin familia registrada',
        body:
            'Crea o únete a una familia en Ajustes de Familia para usar este módulo.',
        actionLabel: 'Ir a Ajustes de Familia',
        onAction: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
      );
    }

    if (_noChild) {
      return _buildEmptyState(
        icon: PhosphorIconsRegular.baby,
        title: 'Sin hijos registrados',
        body: 'Agrega a tu hijo/a para poder registrar su expediente médico.',
        actionLabel: 'Agregar hijo/a',
        onAction: _promptAddChild,
      );
    }

    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ModuleHeroIcon(
              tag: 'modulo-salud',
              icon: PhosphorIconsRegular.firstAidKit,
              size: 26,
              iconSize: 14,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Salud',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark
              ? theme.colorScheme.primary
              : AppTheme.primaryLight,
          unselectedLabelColor: isDark
              ? AppTheme.onSurfaceVariantDark
              : AppTheme.onSurfaceVariantLight,
          indicatorColor: isDark
              ? theme.colorScheme.primary
              : AppTheme.primaryLight,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          dividerColor: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          tabs: const [
            Tab(
              icon: Icon(PhosphorIconsRegular.squaresFour, size: 18),
              text: 'Resumen',
            ),
            Tab(
              icon: Icon(PhosphorIconsRegular.warning, size: 18),
              text: 'Alergias',
            ),
            Tab(
              icon: Icon(PhosphorIconsRegular.syringe, size: 18),
              text: 'Vacunas',
            ),
            Tab(
              icon: Icon(PhosphorIconsRegular.receipt, size: 18),
              text: 'Registros',
            ),
            Tab(
              icon: Icon(PhosphorIconsRegular.ruler, size: 18),
              text: 'Crecimiento',
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              PhosphorIconsRegular.arrowsClockwise,
              color: theme.colorScheme.onSurface,
            ),
            tooltip: 'Actualizar',
            onPressed: _loadMedical,
          ),
          IconButton(
            tooltip: 'Centro de actividad',
            icon: Icon(
              PhosphorIconsRegular.bell,
              color: theme.colorScheme.onSurface,
            ),
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Filtro de hijo: chips visibles bajo el AppBar (el AppBar ya lleva
          // titulo, 5 pestanas y 2 acciones). Solo con 2+ hijos, sin "Todos":
          // el expediente siempre es de un hijo/a.
          if (_children.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s4,
              ),
              child: ChildFilterBar(
                key: const Key('medical-child-filter'),
                children: _children,
                selectedChildId: _selectedChildId,
                showAllOption: false,
                onSelected: (id) async {
                  if (id == null || id == _selectedChildId) return;
                  setState(() {
                    _selectedChildId = id;
                  });
                  await _loadMedical();
                },
              ),
            ),
          Expanded(
            child: _isLoading
                ? const ShimmerList(count: 4)
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSummaryTab(theme, bottomInset),
                      _buildAllergyTab(theme, bottomInset),
                      _buildVaccineTab(theme, bottomInset),
                      _buildRecordsTab(theme, bottomInset),
                      _buildGrowthTab(theme, bottomInset),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          final label = switch (_tabController.index) {
            0 => 'Registrar síntoma',
            1 => 'Registrar alergia',
            2 => 'Registrar vacuna',
            3 => 'Registrar consulta',
            _ => 'Registrar medida',
          };
          return FloatingActionButton.extended(
            heroTag: null,
            onPressed: () {
              switch (_tabController.index) {
                case 0:
                  _logSymptom();
                case 1:
                  _showAddAllergyDialog();
                case 2:
                  _showAddVaccineDialog();
                case 3:
                  _showAddRecordDialog();
                case 4:
                  _showAddGrowthDialog();
              }
            },
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            icon: const Icon(PhosphorIconsRegular.plus),
            label: Text(label),
          );
        },
      ),
    );
  }

  String get _selectedChildName {
    for (final c in _children) {
      if (c['id'] == _selectedChildId) {
        return c['displayName'] as String? ?? 'Hijo/a';
      }
    }
    return 'Hijo/a';
  }

  Future<void> _afterSave(Future<bool> Function() open) async {
    final ok = await open();
    if (ok && mounted) await _loadMedical();
  }

  Future<void> _logSymptom() => _afterSave(
    () => showSymptomSheet(
      context,
      children: _children,
      childId: _selectedChildId,
    ),
  );

  Widget _buildSummaryTab(ThemeData theme, double bottomInset) {
    final name = _selectedChildName;
    return RefreshIndicator(
      onRefresh: _loadMedical,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 104),
        children: [
          Material(
            color: AppTheme.of(context).amberSoft,
            borderRadius: AppRadius.br16,
            child: InkWell(
              key: const Key('medical-emergency-card'),
              borderRadius: AppRadius.br16,
              onTap: _showEmergencyMedicalCard,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: AppSpacing.s12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.firstAidKit,
                        color: AppTheme.of(context).amber,
                      ),
                      AppSpacing.h12,
                      Expanded(
                        child: Text(
                          'Ficha de emergencia',
                          style: AppTypography.sans(
                            fontSize: AppTypography.body16,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const Icon(PhosphorIconsRegular.caretRight),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AppSpacing.v16,
          ChildHealthCard(
            childName: name,
            allergies: _allergies,
            vaccines: _vaccines,
            records: _records,
            onTapAllergies: () => _tabController.animateTo(1),
            onTapVaccines: () => _tabController.animateTo(2),
          ),
          AppSpacing.v16,
          HealthQuickActions(
            onSymptom: _logSymptom,
            onAppointment: () => _afterSave(
              () => showAppointmentSheet(
                context,
                children: _children,
                childId: _selectedChildId,
              ),
            ),
            onMedication: () => _afterSave(
              () => showMedicationSheet(
                context,
                children: _children,
                childId: _selectedChildId,
              ),
            ),
          ),
          AppSpacing.v24,
          GrowthTimeline(
            childName: name,
            events: growthTimeline(
              growth: _growth,
              posts: _posts,
              childName: name,
            ),
          ),
          AppSpacing.v24,
          Text(
            'Historial de salud',
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          AppSpacing.v8,
          HealthHistory(records: _records),
          AppSpacing.v16,
          Text(
            'Esto es un registro familiar. No sustituye la opinión de un profesional de la salud.',
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              color: theme.brightness == Brightness.dark
                  ? AppTheme.onSurfaceVariantDark
                  : AppTheme.onSurfaceVariantLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllergyTab(ThemeData theme, double bottomInset) {
    final isDark = theme.brightness == Brightness.dark;
    if (_allergies.isEmpty) {
      return _buildTabEmpty(
        'Sin alergias registradas',
        'Registra alergias conocidas para mantener informado al otro progenitor.',
        icon: PhosphorIconsRegular.warning,
        actionLabel: 'Registrar alergia',
        onActionPressed: _showAddAllergyDialog,
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMedical,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 104),
        itemCount: _allergies.length,
        itemBuilder: (_, i) {
          final a = _allergies[i] as Map<String, dynamic>;
          final sev = a['severity'] as String? ?? 'leve';
          final (label, color) = _severityLabels[sev] ?? ('Leve', Colors.green);
          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.s16),
            color: theme.colorScheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(PhosphorIconsRegular.warning, color: color),
              ),
              title: Text(
                a['name'] as String? ?? '',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  if ((a['notes'] as String?)?.isNotEmpty == true)
                    Text(
                      a['notes'] as String,
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : Colors.black87,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Eliminar alergia',
                icon: Icon(
                  PhosphorIconsRegular.trash,
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
                onPressed: () => _deleteEntry('allergies', a['id'] as String),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVaccineTab(ThemeData theme, double bottomInset) {
    final isDark = theme.brightness == Brightness.dark;
    if (_vaccines.isEmpty) {
      return _buildTabEmpty(
        'Sin vacunas registradas',
        'Lleva el registro de la cartilla de vacunación de tu hijo/a.',
        icon: PhosphorIconsRegular.syringe,
        actionLabel: 'Registrar vacuna',
        onActionPressed: _showAddVaccineDialog,
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMedical,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 104),
        itemCount: _vaccines.length,
        itemBuilder: (_, i) {
          final v = _vaccines[i] as Map<String, dynamic>;
          final applied = _formatDate(v['applied_date'] as String?);
          final next = _formatDate(v['next_dose_date'] as String?);
          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.s16),
            color: theme.colorScheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                child: Icon(
                  PhosphorIconsRegular.syringe,
                  color: theme.colorScheme.primary,
                ),
              ),
              title: Text(
                v['vaccine_name'] as String? ?? '',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  if (applied != '—')
                    Row(
                      children: [
                        const Icon(
                          PhosphorIconsRegular.checkCircle,
                          size: 14,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Aplicada: $applied',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  if (next != '—')
                    Row(
                      children: [
                        const Icon(
                          PhosphorIconsRegular.clock,
                          size: 14,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Próxima: $next',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  if ((v['notes'] as String?)?.isNotEmpty == true)
                    Text(
                      v['notes'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : Colors.black87,
                      ),
                    ),
                ],
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Eliminar vacuna',
                icon: Icon(
                  PhosphorIconsRegular.trash,
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
                onPressed: () => _deleteEntry('vaccines', v['id'] as String),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecordsTab(ThemeData theme, double bottomInset) {
    final isDark = theme.brightness == Brightness.dark;
    if (_records.isEmpty) {
      return _buildTabEmpty(
        'Sin registros médicos',
        'Agrega citas, recetas o diagnósticos para compartirlos con el otro progenitor.',
        icon: PhosphorIconsRegular.firstAidKit,
        actionLabel: 'Agregar registro médico',
        onActionPressed: _showAddRecordDialog,
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMedical,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 104),
        itemCount: _records.length,
        itemBuilder: (_, i) {
          final r = _records[i] as Map<String, dynamic>;
          final type = r['record_type'] as String? ?? 'otro';
          final (icon, color) =
              _recordTypeIcons[type] ??
              (PhosphorIconsRegular.folderOpen, Colors.grey);
          final date = _formatDate(r['record_date'] as String?);
          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.s16),
            color: theme.colorScheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(icon, color: color),
              ),
              title: Text(
                r['title'] as String? ?? '',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.calendar,
                        size: 13,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppTheme.onSurfaceVariantDark
                              : Colors.grey.shade700,
                        ).tabular,
                      ),
                    ],
                  ),
                  if ((r['doctor_name'] as String?)?.isNotEmpty == true)
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.user,
                          size: 13,
                          color: isDark
                              ? AppTheme.onSurfaceVariantDark
                              : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          r['doctor_name'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  if ((r['description'] as String?)?.isNotEmpty == true)
                    Text(
                      r['description'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if ((r['attachment_file_name'] ?? r['attachmentFileName']) !=
                      null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Icon(
                            PhosphorIconsRegular.paperclip,
                            size: 13,
                            color: isDark
                                ? theme.colorScheme.primary
                                : AppTheme.primaryLight,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              (r['attachment_file_name'] ??
                                      r['attachmentFileName'])
                                  .toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? theme.colorScheme.primary
                                    : AppTheme.primaryLight,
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
                tooltip: 'Eliminar registro médico',
                icon: Icon(
                  PhosphorIconsRegular.trash,
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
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
                  showAppToastVia(
                    messenger,
                    result.errorMessage ?? 'No se pudo abrir el adjunto.',
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildGrowthTab(ThemeData theme, double bottomInset) {
    final isDark = theme.brightness == Brightness.dark;
    if (_growth.isEmpty) {
      return _buildTabEmpty(
        'Sin registros de crecimiento',
        'Registra la estatura y peso de tu hijo/a en cada consulta médica para visualizar su evolución.',
        icon: PhosphorIconsRegular.ruler,
        actionLabel: 'Registrar medición',
        onActionPressed: _showAddGrowthDialog,
      );
    }

    final latest = _growth.first as Map<String, dynamic>;
    final prev = _growth.length > 1 ? _growth[1] as Map<String, dynamic> : null;

    final latestHeight = (latest['height_cm'] as num?)?.toDouble();
    final prevHeight = (prev?['height_cm'] as num?)?.toDouble();
    final diffHeight = (latestHeight != null && prevHeight != null)
        ? latestHeight - prevHeight
        : null;

    final latestWeight = (latest['weight_kg'] as num?)?.toDouble();
    final prevWeight = (prev?['weight_kg'] as num?)?.toDouble();
    final diffWeight = (latestWeight != null && prevWeight != null)
        ? latestWeight - prevWeight
        : null;

    return RefreshIndicator(
      onRefresh: _loadMedical,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 120),
        children: [
          // Banner destacado del último crecimiento
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.surfaceElevatedDark
                  : theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: AppRadius.br24,
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ÚLTIMA MEDICIÓN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: isDark
                            ? AppTheme.primaryDark
                            : AppTheme.primaryLight,
                      ),
                    ),
                    Text(
                      _formatDate(latest['measurement_date'] as String?),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.primaryDark
                            : AppTheme.primaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (latestHeight != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estatura',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${latestHeight.toStringAsFixed(1)} cm',
                              style: AppTypography.mono(
                                fontSize: AppTypography.title22,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : AppTheme.onSurfaceLight,
                              ),
                            ),
                            if (diffHeight != null && diffHeight != 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${diffHeight > 0 ? '+' : ''}${diffHeight.toStringAsFixed(1)} cm vs anterior',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: diffHeight >= 0
                                      ? AppTheme.secondaryDark
                                      : (isDark
                                            ? Colors.orange
                                            : AppTheme.warningTextLight),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    if (latestWeight != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peso',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${latestWeight.toStringAsFixed(2)} kg',
                              style: AppTypography.mono(
                                fontSize: AppTypography.title22,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : AppTheme.onSurfaceLight,
                              ),
                            ),
                            if (diffWeight != null && diffWeight != 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${diffWeight > 0 ? '+' : ''}${diffWeight.toStringAsFixed(2)} kg vs anterior',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: diffWeight >= 0
                                      ? AppTheme.secondaryDark
                                      : (isDark
                                            ? Colors.orange
                                            : AppTheme.warningTextLight),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Tarjeta de Percentiles OMS y Salud Pediátrica
          if (latestHeight != null &&
              latestWeight != null &&
              latestHeight > 0) ...[
            Builder(
              builder: (context) {
                final heightM = latestHeight / 100.0;
                final bmi = latestWeight / (heightM * heightM);
                final bool isNormal = bmi >= 13.5 && bmi <= 18.5;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.surfaceDark
                        : AppTheme.surfaceLight,
                    borderRadius: AppRadius.br24,
                    border: Border.all(
                      color: isDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.secondaryDark.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: AppRadius.br12,
                                  ),
                                  child: Icon(
                                    PhosphorIconsRegular.chartLineUp,
                                    color: AppTheme.secondaryDark,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Curva de Crecimiento OMS',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : AppTheme.onSurfaceLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isNormal
                                  ? AppTheme.secondaryDark.withValues(
                                      alpha: 0.15,
                                    )
                                  : Colors.orange.withValues(alpha: 0.15),
                              borderRadius: AppRadius.br12,
                            ),
                            child: Text(
                              isNormal
                                  ? 'Rango Saludable (P50)'
                                  : 'Requiere Consulta',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isNormal
                                    ? AppTheme.positiveTextColor(isDark)
                                    : (isDark
                                          ? Colors.orange.shade800
                                          : AppTheme.warningTextLight),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'IMC Pediátrico Estimado',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppTheme.onSurfaceVariantDark
                                        : AppTheme.onSurfaceVariantLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${bmi.toStringAsFixed(1)} kg/m²',
                                  style: AppTypography.mono(
                                    fontSize: AppTypography.body16,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppTheme.primaryDark
                                        : AppTheme.primaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Percentil OMS (P15 - P85)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppTheme.onSurfaceVariantDark
                                        : AppTheme.onSurfaceVariantLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Desarrollo Estándar',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : AppTheme.onSurfaceLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 8,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 15,
                                child: Container(
                                  color: Colors.blue.withValues(alpha: 0.35),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 70,
                                child: Container(color: AppTheme.secondaryDark),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 15,
                                child: Container(
                                  color: Colors.amber.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'P15 Bajo',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                            ),
                          ),
                          Text(
                            'P50 Saludable OMS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryDark,
                            ),
                          ),
                          Text(
                            'P85 Alto',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
          Padding(
            padding: const EdgeInsets.only(right: 88),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Historial de Mediciones',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Seguimiento cronológico de talla y peso',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          ..._growth.map((g) {
            final item = g as Map<String, dynamic>;
            final h = item['height_cm'] != null
                ? '${(item['height_cm'] as num).toStringAsFixed(1)} cm'
                : null;
            final w = item['weight_kg'] != null
                ? '${(item['weight_kg'] as num).toStringAsFixed(2)} kg'
                : null;
            final head = item['head_circumference_cm'] != null
                ? 'Cefálico: ${(item['head_circumference_cm'] as num).toStringAsFixed(1)} cm'
                : null;
            final notes = item['notes'] as String?;

            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.s16),
              color: theme.colorScheme.surface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.br24,
                side: BorderSide(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      (isDark ? AppTheme.primaryDark : AppTheme.primaryLight)
                          .withValues(alpha: 0.12),
                  child: Icon(
                    PhosphorIconsRegular.ruler,
                    color: isDark
                        ? AppTheme.primaryDark
                        : AppTheme.primaryLight,
                    size: 20,
                  ),
                ),
                title: Text(
                  [h, w].where((s) => s != null).join(' · '),
                  style: AppTypography.mono(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      'Fecha: ${_formatDate(item['measurement_date'] as String?)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    if (head != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        head,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppTheme.primaryDark
                              : AppTheme.primaryLight,
                        ),
                      ),
                    ],
                    if (notes != null && notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notes,
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'Eliminar medición',
                  icon: const Icon(
                    PhosphorIconsRegular.trash,
                    size: 20,
                    color: Colors.grey,
                  ),
                  onPressed: () => _deleteEntry('growth', item['id'] as String),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTabEmpty(
    String title,
    String body, {
    IconData icon = PhosphorIconsRegular.folderOpen,
    String? actionLabel,
    VoidCallback? onActionPressed,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s16,
          AppSpacing.s16,
          104,
        ),
        child: EmptyStateCard(
          icon: icon,
          illustration: AppIllustrations.medical,
          title: title,
          description: body,
          actionLabel: actionLabel,
          onActionPressed: onActionPressed,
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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Salud',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: EmptyStateCard(
            icon: icon,
            illustration: icon == PhosphorIconsRegular.usersThree
                ? AppIllustrations.family
                : AppIllustrations.children,
            title: title,
            description: body,
            actionLabel: actionLabel,
            onActionPressed: onAction,
          ),
        ),
      ),
    );
  }

  Future<void> _promptAddChild() async {
    final result = await showChildFormSheet(context);
    if (result == null || !mounted) return;
    final id = await familyService.createChild(
      result.displayName,
      birthDate: result.birthDate,
    );
    if (!mounted) return;
    if (id != null) {
      setState(() {
        _noChild = false;
        _isLoading = true;
      });
      await _init();
    } else {
      showAppToast(
        context,
        'No se pudo registrar el hijo/a.',
        duration: const Duration(seconds: 5),
      );
    }
  }
}

import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/family_attachment_picker.dart';
import '../services/family_file_opener.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';

class LegalDocumentsScreen extends StatefulWidget {
  const LegalDocumentsScreen({super.key});

  @override
  State<LegalDocumentsScreen> createState() => _LegalDocumentsScreenState();
}

class _LegalDocumentsScreenState extends State<LegalDocumentsScreen> {
  bool _isLoading = true;
  bool _noFamily = false;
  List<dynamic> _documents = [];
  List<Map<String, dynamic>> _children = [];

  static const _docTypeIconByType = {
    'acta_nacimiento': PhosphorIconsRegular.baby,
    'pasaporte': PhosphorIconsRegular.airplaneTakeoff,
    'seguro': PhosphorIconsRegular.firstAidKit,
    'convenio': PhosphorIconsRegular.scales,
    'otro': PhosphorIconsRegular.file,
  };

  (IconData, Color) _docTypeVisual(String type, bool isDark) {
    final icon = _docTypeIconByType[type] ?? PhosphorIconsRegular.file;
    final color = switch (type) {
      'acta_nacimiento' => isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
      'pasaporte' => isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
      'seguro' => AppTheme.errorColor,
      'convenio' => isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
      _ => isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
    };
    return (icon, color);
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (familyService.familyId == null) {
      setState(() {
        _noFamily = true;
        _isLoading = false;
      });
      return;
    }
    _children = await familyService.fetchChildren();
    await _loadDocs();
  }

  Future<void> _loadDocs() async {
    setState(() => _isLoading = true);
    final docs = await familyService.fetchLegal();
    setState(() {
      _documents = docs;
      _isLoading = false;
    });
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    try {
      final d = DateTime.parse(raw);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return raw;
    }
  }

  Future<void> _showAddDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    String docType = 'acta_nacimiento';
    String? selectedChildId;
    FamilyAttachment? attachment;

    try {
      await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Añadir registro legal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: docType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de registro',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'acta_nacimiento',
                      child: Text('Acta de Nacimiento'),
                    ),
                    DropdownMenuItem(
                      value: 'pasaporte',
                      child: Text('Pasaporte / Visa'),
                    ),
                    DropdownMenuItem(
                      value: 'seguro',
                      child: Text('Póliza de Seguro'),
                    ),
                    DropdownMenuItem(
                      value: 'convenio',
                      child: Text('Convenio Legal'),
                    ),
                    DropdownMenuItem(
                      value: 'otro',
                      child: Text('Otro registro'),
                    ),
                  ],
                  onChanged: (v) => setS(() => docType = v!),
                ),
                const SizedBox(height: 12),
                if (_children.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: selectedChildId,
                    decoration: const InputDecoration(
                      labelText: 'Asignar a hijo/a (opcional)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('General (Familiar)'),
                      ),
                      ..._children.map(
                        (child) => DropdownMenuItem(
                          value: child['id'] as String,
                          child: Text(
                            child['displayName'] as String? ?? 'Hijo/a',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) => setS(() => selectedChildId = v),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descripción / Ubicación',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Fecha de vencimiento',
                    hintText: 'Seleccionar fecha',
                    suffixIcon: Icon(PhosphorIconsRegular.calendar, size: 20),
                    border: OutlineInputBorder(),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: c,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2045),
                    );
                    if (picked != null) {
                      setS(() {
                        dateCtrl.text =
                            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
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
                final ok = await familyService.addLegalDocument(
                  title: titleCtrl.text.trim(),
                  docType: docType,
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                  expiryDate: dateCtrl.text.trim().isEmpty
                      ? null
                      : dateCtrl.text.trim(),
                  childId: selectedChildId,
                  attachmentFileId: attachmentFileId,
                );
                if (c.mounted) Navigator.pop(c);
                if (ok) await _loadDocs();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    } finally {
      titleCtrl.dispose();
      descCtrl.dispose();
      dateCtrl.dispose();
    }
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar'),
        content: const Text('¿Seguro que deseas eliminar este documento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(c, true);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await familyService.deleteLegalDocument(id);
      await _loadDocs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_noFamily) {
      return Scaffold(
        appBar: AppBar(title: const Text('Registros legales')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.s32),
            child: EmptyStateCard(
              icon: PhosphorIconsRegular.scales,
              illustration: AppIllustrations.family,
              title: 'Sin familia registrada',
              description: 'Configura tu familia en Ajustes primero.',
              actionLabel: 'Ir a Ajustes',
              onActionPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Registros legales',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.s16),
              itemCount: 4,
              itemBuilder: (_, _) => const ShimmerListCard(),
            )
          : _documents.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s16,
                  bottomInset + 96,
                ),
                child: EmptyStateCard(
                  icon: PhosphorIconsRegular.file,
                  illustration: AppIllustrations.documents,
                  title: 'Sin registros legales',
                  description:
                      'Registra aquí referencias, notas y fechas de vencimiento de documentos importantes.',
                  actionLabel: 'Añadir registro legal',
                  onActionPressed: _showAddDialog,
                ),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                bottomInset > 0 ? bottomInset + 80 : 80,
              ),
              itemCount: _documents.length,
              itemBuilder: (_, i) {
                final doc = _documents[i] as Map<String, dynamic>;
                final type = doc['doc_type'] as String? ?? 'otro';
                final (icon, color) = _docTypeVisual(type, isDark);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.1),
                      child: Icon(icon, color: color),
                    ),
                    title: Text(
                      doc['title'] as String? ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        if (doc['child_name'] != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark ? AppTheme.primaryDark : AppTheme.primaryLight)
                                  .withValues(alpha: isDark ? 0.18 : 0.1),
                              borderRadius: AppRadius.br12,
                            ),
                            child: Text(
                              'Hijo/a: ${doc['child_name']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        if ((doc['description'] as String?)?.isNotEmpty == true)
                          Text(
                            doc['description'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (doc['expiry_date'] != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.warning,
                                size: 14,
                                color: isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Vence: ${_formatDate(doc['expiry_date'])}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if ((doc['attachment_file_name'] ??
                                doc['attachmentFileName']) !=
                            null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.paperclip,
                                size: 13,
                                color: AppTheme.primaryLight,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  (doc['attachment_file_name'] ??
                                          doc['attachmentFileName'])
                                      .toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(
                        PhosphorIconsRegular.trash,
                        color: Colors.grey,
                      ),
                      onPressed: () => _delete(doc['id'] as String),
                    ),
                    onTap: () async {
                      final fileId =
                          doc['attachment_file_id'] ?? doc['attachmentFileId'];
                      if (fileId == null || familyService.familyId == null) {
                        return;
                      }
                      final result = await openFamilyFileSecurely(
                        familyId: familyService.familyId!,
                        fileId: fileId as String,
                        filename:
                            (doc['attachment_file_name'] ??
                                    doc['attachmentFileName'] ??
                                    doc['title'] ??
                                    'adjunto')
                                .toString(),
                      );
                      if (!result.success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.errorMessage ??
                                  'No se pudo abrir el adjunto.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            ),
      floatingActionButton: (_isLoading || _documents.isEmpty)
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset : 0),
              child: FloatingActionButton(
                heroTag: null,
                onPressed: _showAddDialog,
                child: const Icon(PhosphorIconsRegular.plus),
              ),
            ),
    );
  }
}

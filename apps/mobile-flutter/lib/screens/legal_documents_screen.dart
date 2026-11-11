import 'package:flutter/material.dart';

import '../services/family_attachment_picker.dart';
import '../services/family_file_opener.dart';
import '../services/family_service.dart';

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

  static const _docTypeIcons = {
    'acta_nacimiento': (Icons.child_care, Colors.blue),
    'pasaporte': (Icons.flight_takeoff, Colors.green),
    'seguro': (Icons.health_and_safety, Colors.red),
    'convenio': (Icons.gavel, Colors.purple),
    'otro': (Icons.insert_drive_file, Colors.grey),
  };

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
                    suffixIcon: Icon(Icons.event, size: 20),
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
      await familyService.deleteLegalDocument(id);
      await _loadDocs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    if (_noFamily) {
      return Scaffold(
        appBar: AppBar(title: const Text('Registros legales')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.gavel_outlined,
                  size: 60,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sin familia registrada',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Configura tu familia en Ajustes primero.',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ],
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
          ? const Center(child: CircularProgressIndicator())
          : _documents.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      size: 60,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sin registros legales',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Registra aquí referencias, notas y fechas de vencimiento de documentos importantes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ],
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
                final (icon, color) =
                    _docTypeIcons[type] ??
                    (Icons.insert_drive_file, Colors.grey);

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
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Hijo/a: ${doc['child_name']}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blue.shade700,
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
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 14,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Vence: ${_formatDate(doc['expiry_date'])}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange,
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
                              const Icon(
                                Icons.attach_file,
                                size: 13,
                                color: Color(0xFF0058BE),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  (doc['attachment_file_name'] ??
                                          doc['attachmentFileName'])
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
                        ],
                      ],
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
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
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset : 0),
        child: FloatingActionButton(
          heroTag: null,
          onPressed: _showAddDialog,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/family_attachment_picker.dart';
import '../services/family_file_opener.dart';
import '../services/family_service.dart';
import '../widgets/app_feedback.dart';

class SchoolScreen extends StatefulWidget {
  const SchoolScreen({super.key});

  @override
  State<SchoolScreen> createState() => _SchoolScreenState();
}

class _SchoolScreenState extends State<SchoolScreen> {
  bool _isLoading = true;
  bool _noFamily = false;
  bool _noChild = false;

  String? _selectedChildId;

  List<Map<String, dynamic>> _children = [];

  List<dynamic> _items = [];

  static const _categoryIcons = {
    'circular': (Icons.campaign, Colors.blue),
    'calificacion': (Icons.grade, Colors.orange),
    'pago': (Icons.attach_money, Colors.green),
    'otro': (Icons.folder, Colors.grey),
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
    await _loadItems();
  }

  Future<void> _loadItems() async {
    if (_selectedChildId == null) return;
    setState(() => _isLoading = true);
    final items = await familyService.fetchSchool(_selectedChildId!);
    setState(() {
      _items = items;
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
    final amountCtrl = TextEditingController();
    String category = 'circular';
    FamilyAttachment? attachment;

    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Añadir Aviso Escolar'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'circular',
                      child: Text('Circular / Aviso'),
                    ),
                    DropdownMenuItem(
                      value: 'calificacion',
                      child: Text('Calificación'),
                    ),
                    DropdownMenuItem(
                      value: 'pago',
                      child: Text('Pago escolar'),
                    ),
                    DropdownMenuItem(value: 'otro', child: Text('Otro')),
                  ],
                  onChanged: (v) => setS(() => category = v!),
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
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Fecha del evento (AAAA-MM-DD)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (category == 'pago') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Monto (\$) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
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
                double? amount;
                if (category == 'pago') {
                  amount = double.tryParse(amountCtrl.text.trim());
                  if (amount == null) return;
                }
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
                final ok = await familyService.addSchoolAnnouncement(
                  _selectedChildId!,
                  title: titleCtrl.text.trim(),
                  category: category,
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                  eventDate: dateCtrl.text.trim().isEmpty
                      ? null
                      : dateCtrl.text.trim(),
                  amountMxn: amount,
                  attachmentFileId: attachmentFileId,
                );
                if (c.mounted) Navigator.pop(c);
                if (ok) await _loadItems();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar'),
        content: const Text('¿Seguro que deseas eliminar este registro?'),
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
      await familyService.deleteSchoolAnnouncement(_selectedChildId!, id);
      await _loadItems();
    }
  }

  Future<void> _createChildFromSchool() async {
    final nameCtrl = TextEditingController();
    final birthDateCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Registrar hijo/a'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: birthDateCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fecha de nacimiento (AAAA-MM-DD)',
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
              final childId = await familyService.createChild(
                nameCtrl.text.trim(),
                birthDate: birthDateCtrl.text.trim().isEmpty
                    ? null
                    : birthDateCtrl.text.trim(),
              );
              if (!c.mounted) return;
              Navigator.pop(c);
              if (childId != null) {
                await _init();
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo registrar el hijo/a.'),
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_noFamily) {
      return _buildEmptyScaffold('Sin familia', Icons.family_restroom);
    }
    if (_noChild) {
      return _buildEmptyScaffold(
        'Sin hijos registrados',
        Icons.child_care,
        body: 'Registra al menos un hijo para usar escuela, pagos y avisos.',
        actionLabel: 'Registrar hijo/a',
        onAction: _createChildFromSchool,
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
        actions: [
          if (_children.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButton<String>(
                value: _selectedChildId,
                underline: const SizedBox.shrink(),
                items: _children.map((child) {
                  return DropdownMenuItem<String>(
                    value: child['id'] as String,
                    child: Text(child['displayName'] as String? ?? 'Hijo/a'),
                  );
                }).toList(),
                onChanged: (id) async {
                  setState(() {
                    _selectedChildId = id;
                  });
                  await _loadItems();
                },
              ),
            ),
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? _buildEmptyState(
              'Sin registros escolares',
              'Agrega circulares, calificaciones o pagos pendientes.',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final item = _items[i] as Map<String, dynamic>;
                final cat = item['category'] as String? ?? 'otro';
                final (icon, color) =
                    _categoryIcons[cat] ?? (Icons.folder, Colors.grey);
                final isPago = cat == 'pago';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.1),
                      child: Icon(icon, color: color),
                    ),
                    title: Text(
                      item['title'] as String? ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        if ((item['description'] as String?)?.isNotEmpty ==
                            true)
                          Text(
                            item['description'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (item['event_date'] != null) ...[
                              const Icon(
                                Icons.event,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatDate(item['event_date']),
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(width: 12),
                            ],
                            if (isPago && item['amount_mxn'] != null) ...[
                              Text(
                                '\$${item['amount_mxn']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item['status'] as String? ?? 'pendiente',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.orange.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if ((item['attachment_file_name'] ??
                                item['attachmentFileName']) !=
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
                                  (item['attachment_file_name'] ??
                                          item['attachmentFileName'])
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
                      onPressed: () => _delete(item['id'] as String),
                    ),
                    onTap: () async {
                      final fileId =
                          item['attachment_file_id'] ??
                          item['attachmentFileId'];
                      if (fileId == null || familyService.familyId == null) {
                        return;
                      }
                      final result = await openFamilyFileSecurely(
                        familyId: familyService.familyId!,
                        fileId: fileId as String,
                        filename:
                            (item['attachment_file_name'] ??
                                    item['attachmentFileName'] ??
                                    item['title'] ??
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
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState(String title, String body) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined, size: 60, color: Colors.grey.shade300),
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
          ],
        ),
      ),
    );
  }

  Scaffold _buildEmptyScaffold(
    String title,
    IconData icon, {
    String body = 'Configura tu familia primero.',
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escuela')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 60, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.person_add),
                  label: Text(actionLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

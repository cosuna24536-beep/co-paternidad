import '../utils/money.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/shimmer_loader.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  Timer? _autoRefreshTimer;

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
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _silentLoadItems();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentLoadItems() async {
    if (_selectedChildId == null) return;
    try {
      final items = await familyService.fetchSchool(_selectedChildId!);
      if (mounted) {
        setState(() {
          _items = items;
        });
      }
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

  Future<void> _markAcknowledged(Map<String, dynamic> item) async {
    if (_selectedChildId == null) return;
    final itemId = item['id'] as String;
    final currentStatus = item['status'] as String? ?? 'pendiente';
    final nextStatus = currentStatus == 'pendiente' ? 'visto' : 'pendiente';
    final ok = await familyService.updateSchoolStatus(_selectedChildId!, itemId, nextStatus);
    if (ok) {
      await _loadItems();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextStatus == 'visto'
                  ? '✓ Acuse registrado: Has marcado el aviso como enterado(a).'
                  : 'Estado restablecido a pendiente.',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _splitSchoolExpense(Map<String, dynamic> item) async {
    if (_selectedChildId == null) return;
    final title = item['title'] as String? ?? 'Gasto Escolar';
    final rawAmount = item['amount_mxn'];
    final amount = double.tryParse(rawAmount.toString()) ?? 0.0;
    final half = amount / 2.0;
    final scheme = Theme.of(context).colorScheme;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.call_split, color: scheme.primary),
            SizedBox(width: 8),
            Text('Dividir Gasto al 50%'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Deseas enviar este pago escolar al registro de Gastos compartidos?',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: AppRadius.br12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Concepto: $title', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Monto total escolar: ${fmtMoney(amount, 2)} MXN', style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(
                    'Corresponde a cada padre (50%): ${fmtMoney(half, 2)} MXN',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirmar y Dividir'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      HapticFeedback.mediumImpact();
      final fileId = item['attachment_file_id'] ?? item['attachmentFileId'];
      final ok = await familyService.createExpense(
        childId: _selectedChildId!,
        description: 'Pago escolar: $title (50% mutuo)',
        amountMXN: amount,
        evidenceFileId: fileId as String?,
      );
      if (ok) {
        await familyService.updateSchoolStatus(_selectedChildId!, item['id'] as String, 'pagado');
        await _loadItems();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              content: const Text(
                '✓ Gasto escolar dividido y registrado en Finanzas familiares.',
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo registrar el gasto escolar.')),
        );
      }
    }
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
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Fecha del evento',
                    hintText: 'Seleccionar fecha',
                    suffixIcon: Icon(Icons.calendar_today, size: 20),
                    border: OutlineInputBorder(),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: c,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setS(() {
                        dateCtrl.text =
                            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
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
              backgroundColor: AppTheme.errorColor,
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

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ModuleHeroIcon(tag: 'modulo-escuela', icon: Icons.school_rounded, size: 26, iconSize: 14),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Escuela',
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
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: theme.colorScheme.onSurface),
            tooltip: 'Actualizar avisos',
            onPressed: () async {
              await _loadItems();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Avisos escolares actualizados.'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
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
            icon: Icon(
              Icons.notifications_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: _isLoading
          ? const ShimmerList()
          : _items.isEmpty
          ? _buildEmptyState(
              'Sin registros escolares',
              'Agrega circulares, calificaciones o pagos pendientes.',
            )
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).padding.bottom + 96,
              ),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final item = _items[i] as Map<String, dynamic>;
                final cat = item['category'] as String? ?? 'otro';
                final (icon, color) =
                    _categoryIcons[cat] ?? (Icons.folder, Theme.of(context).colorScheme.onSurfaceVariant);
                final isPago = cat == 'pago';
                final status = item['status'] as String? ?? 'pendiente';
                final isAcknowledged = status == 'visto' || status == 'pagado';
                final isExpenseSplit = status == 'pagado';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.br12,
                    side: BorderSide(
                      color: isAcknowledged
                          ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.4)
                          : (Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.12),
                              radius: 20,
                              child: Icon(icon, color: color, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['title'] as String? ?? '',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (item['event_date'] != null) ...[
                                        Icon(
                                          Icons.event,
                                          size: 13,
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDate(item['event_date']),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      if (item['creator_name'] != null)
                                        Text(
                                          'Por: ${item['creator_name']}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                size: 20,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _delete(item['id'] as String),
                            ),
                          ],
                        ),
                        if ((item['description'] as String?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          Text(
                            item['description'] as String,
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              height: 1.3,
                            ),
                          ),
                        ],
                        if ((item['attachment_file_name'] ??
                                item['attachmentFileName']) !=
                            null) ...[
                          const SizedBox(height: 8),
                          InkWell(
                            borderRadius: AppRadius.br12,
                            onTap: () async {
                              final fileId =
                                  item['attachment_file_id'] ??
                                  item['attachmentFileId'];
                              if (fileId == null ||
                                  familyService.familyId == null) {
                                return;
                              }
                              final result = await openFamilyFileSecurely(
                                familyId: familyService.familyId!,
                                fileId: fileId as String,
                                filename: (item['attachment_file_name'] ??
                                        item['attachmentFileName'] ??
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
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: AppRadius.br12,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.attach_file,
                                    size: 14,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      (item['attachment_file_name'] ??
                                              item['attachmentFileName'])
                                          .toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Divider(height: 1, color: theme.colorScheme.outlineVariant),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Badge de Estado / Doble confirmación
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isExpenseSplit
                                    ? theme.colorScheme.primary.withValues(alpha: 0.12)
                                    : isAcknowledged
                                    ? theme.colorScheme.secondary.withValues(alpha: 0.15)
                                    : theme.colorScheme.tertiary.withValues(alpha: 0.15),
                                borderRadius: AppRadius.br12,
                                border: Border.all(
                                  color: isExpenseSplit
                                      ? theme.colorScheme.primary.withValues(alpha: 0.4)
                                      : isAcknowledged
                                      ? theme.colorScheme.secondary.withValues(alpha: 0.4)
                                      : theme.colorScheme.tertiary.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isExpenseSplit
                                        ? Icons.check_circle
                                        : isAcknowledged
                                        ? Icons.done_all
                                        : Icons.access_time,
                                    size: 13,
                                    color: isExpenseSplit
                                        ? theme.colorScheme.primary
                                        : isAcknowledged
                                        ? theme.colorScheme.secondary
                                        : theme.colorScheme.tertiary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isExpenseSplit
                                        ? 'Dividido al 50%'
                                        : isAcknowledged
                                        ? 'Enterado(a) ✓'
                                        : 'Pendiente de acuse',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isExpenseSplit
                                          ? theme.colorScheme.primary
                                          : isAcknowledged
                                          ? theme.colorScheme.secondary
                                          : theme.colorScheme.tertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Botón para marcar enterado(a)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _markAcknowledged(item),
                              icon: Icon(
                                isAcknowledged
                                    ? Icons.undo
                                    : Icons.check,
                                size: 14,
                                color: isAcknowledged
                                    ? theme.colorScheme.onSurfaceVariant
                                    : theme.colorScheme.primary,
                              ),
                              label: Text(
                                isAcknowledged
                                    ? 'Desmarcar'
                                    : 'Confirmar enterado(a)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isAcknowledged
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            // Botón Dividir Gasto si es categoría pago
                            if (isPago && item['amount_mxn'] != null) ...[
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isExpenseSplit
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.primary,
                                  foregroundColor: isExpenseSplit
                                      ? theme.colorScheme.onSurfaceVariant
                                      : Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: isExpenseSplit
                                    ? null
                                    : () => _splitSchoolExpense(item),
                                icon: const Icon(Icons.call_split, size: 14),
                                label: Text(
                                  'Dividir al 50% (${fmtMoney(double.tryParse(item['amount_mxn'].toString()) ?? 0.0, 2)} MXN)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState(String title, String body) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 96),
        child: AppEmptyState(
          icon: Icons.school_outlined,
          title: title,
          message: body,
          actionLabel: 'Agregar registro',
          onAction: _showAddDialog,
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
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 60, color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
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

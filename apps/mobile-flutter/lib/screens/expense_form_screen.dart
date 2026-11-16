import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/haptic_feedback_service.dart';
import 'package:image_picker/image_picker.dart';
import '../models/expense_logic.dart';
import '../theme/app_theme.dart';

/// Lo que devuelve el formulario al guardar.
class ExpenseFormResult {
  final ExpenseDraft draft;
  final double amount;
  final Uint8List? fileBytes;
  final String? fileName;
  final bool suggested;
  const ExpenseFormResult({
    required this.draft,
    required this.amount,
    required this.fileBytes,
    required this.fileName,
    required this.suggested,
  });
}

bool _isImageName(String? n) {
  final l = (n ?? '').toLowerCase();
  return l.endsWith('.jpg') || l.endsWith('.jpeg') || l.endsWith('.png');
}

/// Formulario de gasto en el orden de OFW: titulo, fecha de compra, categoria,
/// monto, hijo/a, comprobante, privado y guardar. Con [suggestion] sirve para
/// "Sugerir compra" (foto del producto + precio), sin pagar todavia.
class ExpenseFormScreen extends StatefulWidget {
  final List<Map<String, dynamic>> children;
  final int defaultSplitPctA;
  final ExpenseDraft? resume;
  final bool suggestion;
  final Future<void> Function(ExpenseDraft draft) onSaveDraft;
  final Future<String?> Function()? onAddChild;

  const ExpenseFormScreen({
    super.key,
    required this.children,
    required this.defaultSplitPctA,
    required this.onSaveDraft,
    this.resume,
    this.suggestion = false,
    this.onAddChild,
  });

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _notes;
  final _formKey = GlobalKey<FormState>();
  String? _childId;
  late String _category;
  late int _splitPctA;
  DateTime? _purchaseDate;
  DateTime? _dueDate;
  bool _private = false;
  String? _fileName;
  Uint8List? _fileBytes;
  bool _submitted = false;
  late List<Map<String, dynamic>> _children;

  @override
  void initState() {
    super.initState();
    final r = widget.resume;
    _children = widget.children;
    _title = TextEditingController(text: r?.description ?? '');
    _amount = TextEditingController(text: r?.amountText ?? '');
    _notes = TextEditingController(text: r?.notes ?? '');
    _childId = r?.childId ??
        (_children.isNotEmpty ? _children.first['id'] as String? : null);
    _category = r?.category ?? 'otros';
    _splitPctA = r?.splitPctA ?? widget.defaultSplitPctA;
    _purchaseDate = r?.purchaseDate == null
        ? (widget.suggestion ? null : DateTime.now())
        : DateTime.tryParse(r!.purchaseDate!);
    _dueDate = r?.dueDate == null ? null : DateTime.tryParse(r!.dueDate!);
    _private = r?.isPrivate ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  ExpenseDraft _currentDraft() => ExpenseDraft(
    description: _title.text,
    amountText: _amount.text,
    childId: _childId,
    splitPctA: _splitPctA,
    category: _category,
    dueDate: _dueDate == null ? null : _ymd(_dueDate!),
    updatedAt: DateTime.now(),
    purchaseDate: _purchaseDate == null ? null : _ymd(_purchaseDate!),
    notes: _notes.text,
    isPrivate: _private,
  );

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _fileName = picked.name;
      _fileBytes = bytes;
    });
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null) return;
    final f = result.files.single;
    final bytes =
        f.bytes ?? (f.path != null ? await XFile(f.path!).readAsBytes() : null);
    if (bytes == null || !mounted) return;
    setState(() {
      _fileName = f.name;
      _fileBytes = bytes;
    });
  }

  Future<void> _pickDate({required bool due}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (due ? _dueDate : _purchaseDate) ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
      helpText: due ? 'Fecha límite de pago' : 'Fecha de compra',
    );
    if (picked != null) {
      setState(() => due ? _dueDate = picked : _purchaseDate = picked);
    }
  }

  void _save() {
    if (_childId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero agrega un hijo o hija en la familia para registrar gastos.',
          ),
        ),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    _submitted = true;
    AppHaptics.medium();
    Navigator.pop(
      context,
      ExpenseFormResult(
        draft: _currentDraft(),
        amount: amount,
        fileBytes: _fileBytes,
        fileName: _fileName,
        suggested: widget.suggestion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final sug = widget.suggestion;
    final other = 100 - _splitPctA;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(
        text,
        style: AppTypography.sans(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w700,
          color: muted,
        ),
      ),
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_submitted && !sug) widget.onSaveDraft(_currentDraft());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(sug ? 'Sugerir compra' : 'Registrar gasto'),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              children: [
                // 1. Titulo
                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: sug ? '¿Qué quieres comprar?' : 'Título del gasto',
                    hintText: sug ? 'Ej. Mochila escolar' : 'Ej. Uniforme',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Escribe un título'
                      : null,
                ),
                AppSpacing.v16,
                // 2. Fecha de compra
                if (!sug) ...[
                  _DateField(
                    label: 'Fecha de compra',
                    value: _purchaseDate,
                    emptyText: 'Elegir fecha',
                    onTap: () => _pickDate(due: false),
                    format: _ymd,
                  ),
                  AppSpacing.v16,
                ],
                // 3. Categoria (define el reparto)
                label('Categoría'),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final c in kExpenseCategories)
                      ChoiceChip(
                        label: Text(c.label),
                        selected: _category == c.key,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _category = c.key);
                        },
                      ),
                  ],
                ),
                if (!sug) ...[
                  AppSpacing.v12,
                  label('Reparto: tú $_splitPctA% · otro padre/madre $other%'),
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      for (final p in {50, 60, 70, 99, _splitPctA}.toList()
                        ..sort())
                        ChoiceChip(
                          label: Text(p == 99 ? '100/0' : '$p/${100 - p}'),
                          selected: _splitPctA == p,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _splitPctA = p);
                          },
                        ),
                    ],
                  ),
                ],
                AppSpacing.v16,
                // 4. Monto
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: sug ? 'Precio (\$)' : 'Monto (\$)',
                  ),
                  validator: (v) {
                    final n = double.tryParse(
                      (v ?? '').trim().replaceAll(',', '.'),
                    );
                    return (n == null || n <= 0) ? 'Escribe un monto válido' : null;
                  },
                ),
                if (!sug) ...[
                  AppSpacing.v16,
                  _DateField(
                    label: 'Fecha límite (opcional)',
                    value: _dueDate,
                    emptyText: 'Sin fecha límite',
                    onTap: () => _pickDate(due: true),
                    onClear: () => setState(() => _dueDate = null),
                    format: _ymd,
                  ),
                ],
                AppSpacing.v16,
                // 5. Hijos
                if (_children.isEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Agregar hijo/a para asociar gasto'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 48),
                    ),
                    onPressed: widget.onAddChild == null
                        ? null
                        : () async {
                            final id = await widget.onAddChild!();
                            if (id == null || !mounted) return;
                            setState(() {
                              _childId = id;
                              _children = [
                                {'id': id, 'displayName': 'Hijo/a'},
                              ];
                            });
                          },
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _childId,
                    decoration: const InputDecoration(labelText: 'Hijo/a'),
                    items: [
                      for (final c in _children)
                        DropdownMenuItem<String>(
                          value: c['id'] as String,
                          child: Text(c['displayName'] as String? ?? 'Hijo/a'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _childId = v),
                  ),
                AppSpacing.v24,
                // 6. Comprobante (paso explicito)
                label(sug ? 'Foto del producto' : 'Comprobante'),
                _ReceiptStep(
                  suggestion: sug,
                  fileName: _fileName,
                  fileBytes: _fileBytes,
                  onCamera: () => _pickImage(ImageSource.camera),
                  onAttach: () => _showAttachSheet(context),
                  onRemove: () => setState(() {
                    _fileName = null;
                    _fileBytes = null;
                  }),
                ),
                AppSpacing.v16,
                // Notas
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notas (opcional)',
                    alignLabelWithHint: true,
                  ),
                ),
                // 7. Privado
                if (!sug)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Gasto privado'),
                    subtitle: const Text(
                      'Solo tú lo ves y no entra al balance compartido.',
                    ),
                    value: _private,
                    onChanged: (v) => setState(() => _private = v),
                  ),
                AppSpacing.v16,
                // 8. Guardar
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(44, 52),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                    ),
                    child: Text(sug ? 'Enviar sugerencia' : 'Guardar gasto'),
                  ),
                ),
                AppSpacing.v16,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAttachSheet(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galería'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Archivo (PDF o imagen)'),
              onTap: () => Navigator.pop(ctx, 'file'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'gallery') {
      await _pickImage(ImageSource.gallery);
    } else if (choice == 'file') {
      await _pickFile();
    }
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final String emptyText;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String Function(DateTime) format;
  const _DateField({
    required this.label,
    required this.value,
    required this.emptyText,
    required this.onTap,
    required this.format,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadius.br12,
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: (value != null && onClear != null)
              ? IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Quitar fecha',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: onClear,
                )
              : const Icon(Icons.event_outlined),
        ),
        child: Text(value == null ? emptyText : format(value!)),
      ),
    );
  }
}

class _ReceiptStep extends StatelessWidget {
  final bool suggestion;
  final String? fileName;
  final Uint8List? fileBytes;
  final VoidCallback onCamera;
  final VoidCallback onAttach;
  final VoidCallback onRemove;
  const _ReceiptStep({
    required this.suggestion,
    required this.fileName,
    required this.fileBytes,
    required this.onCamera,
    required this.onAttach,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final outline = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;

    if (fileBytes != null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          borderRadius: AppRadius.br16,
          border: Border.all(color: outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isImageName(fileName))
              ClipRRect(
                borderRadius: AppRadius.br12,
                child: Image.memory(
                  fileBytes!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: 'Vista previa del comprobante',
                ),
              )
            else
              Row(
                children: [
                  Icon(Icons.picture_as_pdf_outlined, color: primary),
                  AppSpacing.h8,
                  Expanded(
                    child: Text(
                      fileName ?? 'Archivo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            AppSpacing.v8,
            Row(
              children: [
                Icon(Icons.check_circle, size: 18, color: primary),
                AppSpacing.h4,
                Expanded(
                  child: Text(
                    suggestion ? 'Foto lista para enviar' : 'Comprobante listo para enviar',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onCamera,
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Repetir'),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
                ),
                IconButton(
                  onPressed: onRemove,
                  tooltip: 'Quitar comprobante',
                  icon: const Icon(Icons.delete_outline),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onCamera,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(
              suggestion ? 'Tomar foto del producto' : 'Tomar foto del comprobante',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(44, 52),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            ),
          ),
        ),
        AppSpacing.v8,
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onAttach,
            icon: const Icon(Icons.attach_file),
            label: const Text('Escanear o adjuntar'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 48),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            ),
          ),
        ),
      ],
    );
  }
}

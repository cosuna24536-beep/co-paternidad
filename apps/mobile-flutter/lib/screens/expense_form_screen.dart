import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../utils/money.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/haptic_feedback_service.dart';
import 'package:image_picker/image_picker.dart';
import '../models/expense_logic.dart';
import '../theme/app_theme.dart';
import '../widgets/app_custom_icon.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/option_choice.dart';
import '../widgets/blur_validated_field.dart';
import '../widgets/disabled_reason.dart';
import '../models/form_hints.dart';
import '../widgets/app_notice.dart';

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
    _childId =
        r?.childId ??
        (_children.isNotEmpty ? _children.first['id'] as String? : null);
    _category = r?.category ?? 'otros';
    _splitPctA = r?.splitPctA ?? widget.defaultSplitPctA;
    _purchaseDate = r?.purchaseDate == null
        ? (widget.suggestion ? null : DateTime.now())
        : DateTime.tryParse(r!.purchaseDate!);
    _dueDate = r?.dueDate == null ? null : DateTime.tryParse(r!.dueDate!);
    _private = r?.isPrivate ?? false;
    _title.addListener(_refreshHint);
    _amount.addListener(_refreshHint);
  }

  void _refreshHint() {
    if (mounted) setState(() {});
  }

  String? get _stepHint => expenseStepHint(
    step: _step,
    title: _title.text,
    amount: _amount.text,
    childId: _childId,
  );

  @override
  void dispose() {
    _title.removeListener(_refreshHint);
    _amount.removeListener(_refreshHint);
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
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null) return;
    final f = result;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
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

  bool _prepare() {
    if (_childId == null) {
      showAppToast(context, 'Primero agrega un hijo o hija en la familia para registrar gastos.', duration: const Duration(seconds: 5));
      return false;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    _submitted = true;
    AppHaptics.medium();
    return true;
  }

  void _finish() {
    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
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

  int _step = 0;
  bool _forward = true;
  static const int _steps = 4;

  void _goTo(int s) {
    HapticFeedback.selectionClick();
    setState(() {
      _forward = s > _step;
      _step = s;
    });
  }

  void _next() {
    if (_step == 0 || _step == 1) {
      if (!(_formKey.currentState?.validate() ?? false)) return;
    }
    if (_step == 2 && _childId == null) {
      showAppToast(context, 'Elige a quién corresponde el gasto o agrega un hijo/a.', duration: const Duration(seconds: 5));
      return;
    }
    _goTo(_step + 1);
  }

  void _addQuickAmount(int delta) {
    HapticFeedback.selectionClick();
    final current =
        double.tryParse(_amount.text.trim().replaceAll(',', '.')) ?? 0;
    final next = current + delta;
    final formatted = next % 1 == 0
        ? next.toInt().toString()
        : next.toStringAsFixed(2);
    setState(() {
      _amount.text = formatted;
      _amount.selection = TextSelection.collapsed(offset: formatted.length);
    });
  }

  void _onKeypadTap(String key) {
    HapticFeedback.selectionClick();
    final text = _amount.text;
    String next = text;
    if (key == '⌫') {
      if (text.isNotEmpty) next = text.substring(0, text.length - 1);
    } else if (key == '.') {
      if (!text.contains('.')) next = text.isEmpty ? '0.' : '$text.';
    } else {
      final dotIdx = text.indexOf('.');
      if (dotIdx != -1 && text.length - dotIdx > 2) return;
      if (text.length >= 10) return;
      next = text == '0' ? key : '$text$key';
    }
    setState(() {
      _amount.text = next;
      _amount.selection = TextSelection.collapsed(offset: next.length);
    });
  }

  Widget _buildQuickAmountsAndKeypad(ThemeData theme) {
    final palette = AppTheme.of(context);
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSpacing.v12,
        Row(
          children: [
            for (final delta in const [100, 500, 1000]) ...[
              if (delta != 100) AppSpacing.h8,
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    backgroundColor: palette.primarySoft,
                    foregroundColor: palette.primary,
                    side: BorderSide(
                      color: palette.primary.withValues(alpha: 0.25),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                  ),
                  onPressed: () => _addQuickAmount(delta),
                  child: Text(
                    '+\$$delta',
                    style: AppTypography.display(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        AppSpacing.v12,
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.35,
          children: [
            for (final k in keys)
              Material(
                color: palette.surfaceMuted,
                borderRadius: AppRadius.br12,
                child: InkWell(
                  borderRadius: AppRadius.br12,
                  onTap: () => _onKeypadTap(k),
                  child: Center(
                    child: k == '⌫'
                        ? Icon(
                            PhosphorIconsRegular.backspace,
                            size: 20,
                            color: palette.onSurface,
                          )
                        : Text(
                            k,
                            style: AppTypography.display(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  static const _stepTitles = [
    'Qué se compró',
    'Cuánto y cómo se reparte',
    'Para quién y comprobante',
    'Revisa y guarda',
  ];

  Widget _summaryCard(ThemeData theme) {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    final other = 100 - _splitPctA;
    final lines = <String>[
      'Gasto: ${_title.text.trim().isEmpty ? '-' : _title.text.trim()}',
      if (!widget.suggestion)
        _private
            ? 'Privado: sin reparto'
            : 'Reparto: tú $_splitPctA% · otro $other%',
      'Categoría: ${kExpenseCategories.firstWhere((c) => c.key == _category).label}',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: AppRadius.br16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Text(
                  'Monto: ',
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                Expanded(
                  child: Text(
                    amount == null ? '-' : fmtMoney(amount, 2),
                    textAlign: TextAlign.right,
                    style: AppTypography.mono(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                l,
                style: TextStyle(color: theme.colorScheme.onSurface),
              ),
            ),
        ],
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

    final stepBodies = <List<Widget>>[
      [
        BlurValidatedField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: sug ? '¿Qué quieres comprar?' : 'Título del gasto',
            hintText: sug ? 'Ej. Mochila escolar' : 'Ej. Uniforme',
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty
              ? 'Falta el título. Escribe cómo reconocer este gasto, por ejemplo: Uniforme.'
              : null,
        ),
        AppSpacing.v16,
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
        label('Categoría'),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final c in kExpenseCategories)
              AnimatedScale(
                scale: _category == c.key ? 1.08 : 1.0,
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : AppMotion.release,
                curve: AppMotion.spring,
                child: ChoiceChip(
                  label: Text(c.label),
                  selected: _category == c.key,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _category = c.key);
                  },
                ),
              ),
          ],
        ),
      ],
      [
        BlurValidatedField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: sug ? 'Precio (\$ MXN)' : 'Monto (\$ MXN)',
          ),
          validator: (v) {
            final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
            return (n == null || n <= 0)
                ? 'Escribe el monto en pesos, por ejemplo 350.50.'
                : null;
          },
        ),
        _buildQuickAmountsAndKeypad(theme),
        if (!sug) ...[
          AppSpacing.v12,
          label('Reparto: tú $_splitPctA% · otro padre/madre $other%'),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final p in {50, 60, 70, 99, _splitPctA}.toList()..sort())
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
      ],
      [
        if (_children.isEmpty)
          OutlinedButton.icon(
            icon: const Icon(PhosphorIconsRegular.userPlus),
            label: const Text('Agregar hijo/a para asociar gasto'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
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
          _children.length < 5
              ? OptionChoice<String>(
                  label: 'Hijo/a',
                  value: _childId,
                  options: [
                    for (final c in _children)
                      OptionChoiceItem<String>(
                        c['id'] as String,
                        c['displayName'] as String? ?? 'Hijo/a',
                      ),
                  ],
                  onChanged: (v) => setState(() => _childId = v),
                )
              : DropdownButtonFormField<String>(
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
        Row(
          children: [
            AppCustomIcon(
              AppCustomIconId.comprobante,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            AppSpacing.h8,
            Expanded(child: label(sug ? 'Foto del producto' : 'Comprobante')),
          ],
        ),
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
      ],
      [
        _summaryCard(theme),
        AppSpacing.v16,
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
      ],
    ];

    final isLast = _step == _steps - 1;
    final off = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          if (!_submitted && !sug) widget.onSaveDraft(_currentDraft());
        } else {
          _goTo(_step - 1);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(sug ? 'Sugerir compra' : 'Registrar gasto')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    AppSpacing.s8,
                    AppSpacing.s16,
                    AppSpacing.s8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Paso ${_step + 1} de $_steps · ${_stepTitles[_step]}',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      AppSpacing.v8,
                      Row(
                        children: [
                          for (var i = 0; i < _steps; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: AnimatedContainer(
                                duration: off
                                    ? Duration.zero
                                    : const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i <= _step
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.primary.withValues(
                                          alpha: 0.15,
                                        ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: off
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) {
                      final inbound = child.key == ValueKey<int>(_step);
                      final dx = _forward ? 0.12 : -0.12;
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(inbound ? dx : 0, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: ListView(
                      key: ValueKey<int>(_step),
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      children: staggerAll(stepBodies[_step]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    AppSpacing.s8,
                    AppSpacing.s16,
                    AppSpacing.s16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: () => _goTo(_step - 1),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(96, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br16,
                            ),
                          ),
                          child: const Text('Atrás'),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                      ],
                      Expanded(
                        child: isLast
                            ? MorphingButton(
                                label: sug
                                    ? 'Enviar sugerencia'
                                    : 'Guardar gasto',
                                onPressed: _prepare,
                                onCompleted: _finish,
                              )
                            : FilledButton(
                                onPressed: _stepHint == null ? _next : null,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(44, 52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.br16,
                                  ),
                                ),
                                child: const Text('Siguiente'),
                              ),
                      ),
                    ],
                  ),
                  if (!isLast) DisabledReason(reason: _stepHint),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAttachSheet(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(PhosphorIconsRegular.images),
              title: const Text('Galería'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(PhosphorIconsRegular.filePdf),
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
                  icon: const Icon(PhosphorIconsRegular.x),
                  tooltip: 'Quitar fecha',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: onClear,
                )
              : const Icon(PhosphorIconsRegular.calendar),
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
                  Icon(PhosphorIconsRegular.filePdf, color: primary),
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
                Icon(
                  PhosphorIconsRegular.checkCircle,
                  size: 18,
                  color: primary,
                ),
                AppSpacing.h4,
                Expanded(
                  child: Text(
                    suggestion
                        ? 'Foto lista para enviar'
                        : 'Comprobante listo para enviar',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onCamera,
                  icon: const Icon(PhosphorIconsRegular.camera, size: 18),
                  label: const Text('Repetir'),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
                ),
                IconButton(
                  onPressed: onRemove,
                  tooltip: 'Quitar comprobante',
                  icon: const Icon(PhosphorIconsRegular.trash),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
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
            icon: const Icon(PhosphorIconsRegular.camera),
            label: Text(
              suggestion
                  ? 'Tomar foto del producto'
                  : 'Tomar foto del comprobante',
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
            icon: const Icon(PhosphorIconsRegular.paperclip),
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

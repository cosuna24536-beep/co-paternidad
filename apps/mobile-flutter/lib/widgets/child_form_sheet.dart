import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_motion.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_theme.dart';
import 'family_avatar.dart';

/// Formatea una fecha como `AAAA-MM-DD`.
String formatYmd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Formatea una fecha legible como `DD/MM/AAAA`.
String formatDmy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year.toString().padLeft(4, '0')}';

/// Parsea una fecha `AAAA-MM-DD` (o ISO) sin desplazar por zona horaria.
DateTime? parseYmd(String? raw) {
  final clean = raw?.trim();
  if (clean == null || clean.isEmpty) return null;
  final datePart = clean.length >= 10 ? clean.substring(0, 10) : clean;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(datePart);
  if (match != null) {
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final parsed = DateTime(y, m, d);
    if (parsed.year == y && parsed.month == m && parsed.day == d) {
      return parsed;
    }
    return null;
  }
  return DateTime.tryParse(clean);
}

/// Calcula la edad legible (`"6 años"`, `"8 meses"`, `"1 año"`) o `"Edad sin registrar"`.
String formatChildAge(DateTime? birthDate, {DateTime? now}) {
  if (birthDate == null) return 'Edad sin registrar';
  final current = now ?? DateTime.now();
  int years = current.year - birthDate.year;
  if (current.month < birthDate.month ||
      (current.month == birthDate.month && current.day < birthDate.day)) {
    years--;
  }
  if (years < 0) return 'Edad sin registrar';
  if (years == 0) {
    int months =
        (current.year - birthDate.year) * 12 + (current.month - birthDate.month);
    if (current.day < birthDate.day) months--;
    if (months <= 0) return 'Recién nacido/a';
    return months == 1 ? '1 mes' : '$months meses';
  }
  return years == 1 ? '1 año' : '$years años';
}

/// Calcula la edad legible a partir de un valor crudo (`String?` o `DateTime?`).
String formatChildAgeFromRaw(Object? raw, {DateTime? now}) {
  if (raw == null) return 'Edad sin registrar';
  if (raw is DateTime) return formatChildAge(raw, now: now);
  final str = raw.toString().trim();
  if (str.isEmpty) return 'Edad sin registrar';
  final parsed = parseYmd(str);
  if (parsed == null) return 'Edad sin registrar';
  return formatChildAge(parsed, now: now);
}

/// Resultado del formulario unificado de alta/edición de hijo/a.
class ChildFormResult {
  final String displayName;
  final String? birthDate;

  const ChildFormResult({required this.displayName, this.birthDate});
}

/// Campo reutilizable con `showDatePicker` nativo, edad en vivo y botón para limpiar.
class ChildBirthDateField extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String label;

  const ChildBirthDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Fecha de nacimiento (opcional)',
  });

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = DateTime(1990, 1, 1);
    final fallbackInitial = DateTime(today.year - 6, today.month, today.day);
    final initial = value != null && !value!.isAfter(today) && !value!.isBefore(firstDate)
        ? value!
        : fallbackInitial;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: today,
      helpText: 'Fecha de nacimiento',
    );
    if (picked != null) {
      onChanged(DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.sans(
            fontWeight: FontWeight.w600,
            fontSize: AppTypography.label14,
            color: theme.colorScheme.onSurface,
          ),
        ),
        AppSpacing.v8,
        Container(
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: AppRadius.br16,
            border: Border.all(color: palette.outline),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: AppRadius.br16,
                  onTap: () => _pickDate(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.cake,
                          size: 20,
                          color: value != null
                              ? palette.primary
                              : palette.onSurfaceVariant,
                        ),
                        AppSpacing.h12,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                value != null
                                    ? formatDmy(value!)
                                    : 'Seleccionar fecha',
                                style: AppTypography.sans(
                                  fontSize: AppTypography.label14,
                                  fontWeight: value != null
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: value != null
                                      ? theme.colorScheme.onSurface
                                      : palette.onSurfaceVariant,
                                ),
                              ),
                              if (value != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  formatChildAge(value),
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.caption12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (value != null)
                IconButton(
                  tooltip: 'Quitar fecha',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsRegular.x,
                    size: 18,
                    color: palette.onSurfaceVariant,
                  ),
                  onPressed: () => onChanged(null),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s12),
                  child: Icon(
                    PhosphorIconsRegular.calendar,
                    size: 18,
                    color: palette.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Abre la hoja unificada para registrar o editar un hijo/a con calendario nativo.
Future<ChildFormResult?> showChildFormSheet(
  BuildContext context, {
  String? initialName,
  String? initialBirthDate,
  bool isEditing = false,
}) {
  return showModalBottomSheet<ChildFormResult>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ChildFormSheetBody(
      initialName: initialName,
      initialBirthDate: parseYmd(initialBirthDate),
      isEditing: isEditing,
    ),
  );
}

class _ChildFormSheetBody extends StatefulWidget {
  final String? initialName;
  final DateTime? initialBirthDate;
  final bool isEditing;

  const _ChildFormSheetBody({
    this.initialName,
    this.initialBirthDate,
    required this.isEditing,
  });

  @override
  State<_ChildFormSheetBody> createState() => _ChildFormSheetBodyState();
}

class _ChildFormSheetBodyState extends State<_ChildFormSheetBody> {
  late final TextEditingController _nameController;
  DateTime? _birthDate;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _birthDate = widget.initialBirthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Escribe el nombre del hijo/a');
      return;
    }
    if (name.length > 80) {
      setState(() => _nameError = 'Máximo 80 caracteres');
      return;
    }
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(
      ChildFormResult(
        displayName: name,
        birthDate: _birthDate != null ? formatYmd(_birthDate!) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppTheme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final previewName = _nameController.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s12,
        AppSpacing.s24,
        AppSpacing.s24 + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.outline,
                  borderRadius: AppRadius.br12,
                ),
              ),
            ),
            AppSpacing.v16,
            Row(
              children: [
                FamilyAvatar(
                  variant: FamilyAvatarVariant.forChild(
                    name: previewName.isEmpty ? 'Mateo' : previewName,
                  ),
                  radius: 24,
                ),
                AppSpacing.h12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isEditing ? 'Editar datos del hijo/a' : 'Agregar hijo/a',
                        style: AppTypography.display(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isEditing
                            ? 'Actualiza nombre o fecha de nacimiento.'
                            : 'Puedes capturar la edad ahora o después.',
                        style: AppTypography.sans(
                          fontSize: AppTypography.caption12,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.v24,
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: 80,
              onChanged: (_) {
                setState(() {
                  if (_nameError != null) _nameError = null;
                });
              },
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Nombre *',
                hintText: 'Ej. Mateo',
                errorText: _nameError,
                counterText: '',
              ),
            ),
            AppSpacing.v16,
            ChildBirthDateField(
              value: _birthDate,
              onChanged: (d) => setState(() => _birthDate = d),
            ),
            AppSpacing.v24,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                ),
                AppSpacing.h12,
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                    ),
                    onPressed: _submit,
                    child: Text(widget.isEditing ? 'Guardar cambios' : 'Registrar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo de confirmación explícita para quitar/archivar lógicamente un hijo/a.
Future<bool> showDeleteChildConfirmation(
  BuildContext context, {
  required String childName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('¿Quitar a $childName?'),
      content: const Text(
        'Se ocultará de las listas activas de la familia. Los gastos, eventos y acuerdos históricos vinculados se conservarán para trazabilidad.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.errorColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Quitar hijo/a'),
        ),
      ],
    ),
  );
  return result == true;
}

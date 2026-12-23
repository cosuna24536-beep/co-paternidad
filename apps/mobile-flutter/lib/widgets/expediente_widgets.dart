import 'dart:async';
import 'dart:math' as math;
import 'app_notice.dart';
import 'app_motion.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../models/expediente.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import 'app_custom_icon.dart';
import 'family_avatar.dart';
import 'status_badge.dart';

Color _muted(bool dark) =>
    dark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;
Color _line(bool dark) => dark ? AppTheme.outlineDark : AppTheme.outlineLight;

BoxDecoration _cardDeco(bool dark) => BoxDecoration(
  color: dark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
  borderRadius: AppRadius.br24,
  border: Border.all(color: _line(dark)),
);

// ── Anillo de progreso (plano, sin gradiente) ───────────────────────────────

class ProgressRing extends StatelessWidget {
  final double progress;
  final String label;
  final double size;
  const ProgressRing({
    super.key,
    required this.progress,
    required this.label,
    this.size = 72,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              progress.clamp(0.0, 1.0),
              Theme.of(context).colorScheme.primary,
              _line(dark),
            ),
          ),
          Text(
            label,
            style: AppTypography.mono(
              fontSize: AppTypography.label14,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color track;
  _RingPainter(this.progress, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const w = 8.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(w / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    if (progress > 0) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * progress, false, p..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.progress != progress || o.color != color || o.track != track;
}

// ── Hoja base ───────────────────────────────────────────────────────────────

Future<T?> _showSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
    ),
    builder: (_) => child,
  );
}

class _SheetFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const _SheetFrame({required this.title, this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24,
          AppSpacing.s24,
          AppSpacing.s24,
          AppSpacing.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppTypography.sans(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            if (subtitle != null) ...[
              AppSpacing.v4,
              Text(
                subtitle!,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: _muted(dark),
                ),
              ),
            ],
            AppSpacing.v16,
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ChildPicker extends StatelessWidget {
  final List<Map<String, dynamic>> children;
  final String? selectedId;
  final ValueChanged<String> onChanged;
  const _ChildPicker({
    required this.children,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (children.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: [
          for (final c in children)
            ChoiceChip(
              label: Text(c['displayName'] as String? ?? 'Hijo/a'),
              selected: c['id'] == selectedId,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => onChanged(c['id'] as String),
            ),
        ],
      ),
    );
  }
}

Widget _primaryButton(String label, VoidCallback? onTap, {bool busy = false}) {
  return SizedBox(
    width: double.infinity,
    height: 48,
    child: ElevatedButton(
      onPressed: busy ? null : onTap,
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
        elevation: 0,
      ),
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    ),
  );
}

String _childName(List<Map<String, dynamic>> kids, String? id) {
  for (final c in kids) {
    if (c['id'] == id) return c['displayName'] as String? ?? 'Hijo/a';
  }
  return 'Hijo/a';
}

void _toast(BuildContext context, String msg) {
  showAppToast(context, msg);
}

// ── Registrar sintoma (chips) ───────────────────────────────────────────────

/// Devuelve true si se guardo.
Future<bool> showSymptomSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> children,
  String? childId,
}) async {
  final ok = await _showSheet<bool>(
    context,
    _SymptomSheet(children: children, childId: childId),
  );
  return ok == true;
}

class _SymptomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> children;
  final String? childId;
  const _SymptomSheet({required this.children, this.childId});
  @override
  State<_SymptomSheet> createState() => _SymptomSheetState();
}

class _SymptomSheetState extends State<_SymptomSheet> {
  final _selected = <String>{};
  final _note = TextEditingController();
  late String? _childId = widget.childId ??
      (widget.children.isEmpty ? null : widget.children.first['id'] as String);
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selected.isEmpty || _childId == null) return;
    setState(() => _busy = true);
    final note = _note.text.trim();
    final ok = await familyService.addMedicalRecord(
      _childId!,
      title: buildSymptomTitle(
        symptomOptions.where(_selected.contains).toList(),
      ),
      recordDate: isoDate(DateTime.now()),
      recordType: 'otro',
      description: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
      _toast(context, 'No se pudo guardar. Intenta de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Registrar síntoma',
      subtitle: 'Toca lo que observas. Es un registro, no un diagnóstico.',
      children: [
        _ChildPicker(
          children: widget.children,
          selectedId: _childId,
          onChanged: (id) => setState(() => _childId = id),
        ),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final s in symptomOptions)
              FilterChip(
                label: Text(s),
                selected: _selected.contains(s),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => v ? _selected.add(s) : _selected.remove(s));
                },
              ),
          ],
        ),
        AppSpacing.v16,
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 300,
          decoration: const InputDecoration(
            labelText: 'Nota (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        AppSpacing.v8,
        _primaryButton(
          'Guardar síntoma',
          _selected.isEmpty ? null : _save,
          busy: _busy,
        ),
      ],
    );
  }
}

// ── Registrar medicamento ───────────────────────────────────────────────────

Future<bool> showMedicationSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> children,
  String? childId,
}) async {
  final ok = await _showSheet<bool>(
    context,
    _MedicationSheet(children: children, childId: childId),
  );
  return ok == true;
}

class _MedicationSheet extends StatefulWidget {
  final List<Map<String, dynamic>> children;
  final String? childId;
  const _MedicationSheet({required this.children, this.childId});
  @override
  State<_MedicationSheet> createState() => _MedicationSheetState();
}

class _MedicationSheetState extends State<_MedicationSheet> {
  final _name = TextEditingController();
  final _dose = TextEditingController();
  late String? _childId = widget.childId ??
      (widget.children.isEmpty ? null : widget.children.first['id'] as String);
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _childId == null) return;
    setState(() => _busy = true);
    final dose = _dose.text.trim();
    final ok = await familyService.addMedicalRecord(
      _childId!,
      title: buildMedicationTitle(_name.text),
      recordDate: isoDate(DateTime.now()),
      recordType: 'receta',
      description: dose.isEmpty ? null : 'Indicación: $dose',
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
      _toast(context, 'No se pudo guardar. Intenta de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Registrar medicamento',
      subtitle: 'Anota lo que se dio y la indicación del médico, si la hay.',
      children: [
        _ChildPicker(
          children: widget.children,
          selectedId: _childId,
          onChanged: (id) => setState(() => _childId = id),
        ),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Medicamento *',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        AppSpacing.v12,
        TextField(
          controller: _dose,
          decoration: const InputDecoration(
            labelText: 'Indicación (opcional)',
            helperText: 'Tal como la indicó el médico',
            border: OutlineInputBorder(),
          ),
        ),
        AppSpacing.v16,
        _primaryButton(
          'Guardar medicamento',
          _name.text.trim().isEmpty ? null : _save,
          busy: _busy,
        ),
      ],
    );
  }
}

// ── Registrar cita ──────────────────────────────────────────────────────────

Future<bool> showAppointmentSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> children,
  String? childId,
}) async {
  final ok = await _showSheet<bool>(
    context,
    _AppointmentSheet(children: children, childId: childId),
  );
  return ok == true;
}

class _AppointmentSheet extends StatefulWidget {
  final List<Map<String, dynamic>> children;
  final String? childId;
  const _AppointmentSheet({required this.children, this.childId});
  @override
  State<_AppointmentSheet> createState() => _AppointmentSheetState();
}

class _AppointmentSheetState extends State<_AppointmentSheet> {
  final _title = TextEditingController();
  final _doctor = TextEditingController();
  DateTime _date = DateTime.now();
  late String? _childId = widget.childId ??
      (widget.children.isEmpty ? null : widget.children.first['id'] as String);
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _doctor.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _childId == null) return;
    setState(() => _busy = true);
    final doctor = _doctor.text.trim();
    final ok = await familyService.addMedicalRecord(
      _childId!,
      title: _title.text.trim(),
      recordDate: isoDate(_date),
      recordType: 'cita',
      doctorName: doctor.isEmpty ? null : doctor,
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
      _toast(context, 'No se pudo guardar. Intenta de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = dayLabel(isoDate(_date), DateTime.now());
    return _SheetFrame(
      title: 'Registrar cita',
      subtitle: 'Guarda la fecha para que ambos la tengan a la vista.',
      children: [
        _ChildPicker(
          children: widget.children,
          selectedId: _childId,
          onChanged: (id) => setState(() => _childId = id),
        ),
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Motivo de la cita *',
            hintText: 'Ej. Revisión de rutina',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        AppSpacing.v12,
        TextField(
          controller: _doctor,
          decoration: const InputDecoration(
            labelText: 'Doctor/a (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        AppSpacing.v12,
        SizedBox(
          height: 48,
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(PhosphorIconsRegular.calendar),
            label: Text('Fecha: $label'),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            ),
          ),
        ),
        AppSpacing.v16,
        _primaryButton(
          'Guardar cita',
          _title.text.trim().isEmpty ? null : _save,
          busy: _busy,
        ),
      ],
    );
  }
}

// ── Registro diario por categoria con temporizador ──────────────────────────

Future<bool> showDailyLogSheet(
  BuildContext context, {
  required DailyCategory category,
  required List<Map<String, dynamic>> children,
  String? childId,
}) async {
  final ok = await _showSheet<bool>(
    context,
    _DailyLogSheet(category: category, children: children, childId: childId),
  );
  return ok == true;
}

class _DailyLogSheet extends StatefulWidget {
  final DailyCategory category;
  final List<Map<String, dynamic>> children;
  final String? childId;
  const _DailyLogSheet({
    required this.category,
    required this.children,
    this.childId,
  });
  @override
  State<_DailyLogSheet> createState() => _DailyLogSheetState();
}

class _DailyLogSheetState extends State<_DailyLogSheet> {
  final _note = TextEditingController();
  late String? _childId = widget.childId ??
      (widget.children.isEmpty ? null : widget.children.first['id'] as String);
  Timer? _ticker;
  final _watch = Stopwatch();
  String? _mood;
  bool _busy = false;

  bool get _timed => widget.category.timed;
  bool get _running => _watch.isRunning;

  @override
  void dispose() {
    _ticker?.cancel();
    _note.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_running) {
        _watch.stop();
        _ticker?.cancel();
      } else {
        _watch.start();
        _ticker = Timer.periodic(
          const Duration(seconds: 1),
          (_) => mounted ? setState(() {}) : null,
        );
      }
    });
  }

  bool get _canSave {
    if (_childId == null) return false;
    if (widget.category.key == 'Ánimo') return _mood != null;
    return _watch.elapsed.inSeconds > 0 || _note.text.trim().isNotEmpty;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    _watch.stop();
    setState(() => _busy = true);
    final parts = <String>[
      if (widget.category.key == 'Ánimo') _mood!,
      if (_timed && _watch.elapsed.inSeconds > 0) durationText(_watch.elapsed),
      if (_note.text.trim().isNotEmpty) _note.text.trim(),
    ];
    final ok = await familyService.createDiaryPost(
      content: buildDiaryContent(
        widget.category.key,
        parts.join(' · '),
        childName: _childName(widget.children, _childId),
      ),
      authorName: authService.currentUser?.displayName ?? 'Usuario',
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
      _toast(context, 'No se pudo guardar. Intenta de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return _SheetFrame(
      title: widget.category.label,
      subtitle: _timed
          ? 'Inicia el temporizador o escribe una nota.'
          : 'Elige cómo estuvo hoy.',
      children: [
        _ChildPicker(
          children: widget.children,
          selectedId: _childId,
          onChanged: (id) => setState(() => _childId = id),
        ),
        if (_timed) ...[
          Center(
            child: Text(
              formatDuration(_watch.elapsed),
              style: AppTypography.mono(
                fontSize: AppTypography.display44,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          AppSpacing.v12,
          SizedBox(
            height: 48,
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _toggle,
              icon: Icon(_running ? PhosphorIconsRegular.pause : PhosphorIconsRegular.play),
              label: Text(_running ? 'Pausar' : (_watch.elapsed.inSeconds > 0 ? 'Reanudar' : 'Iniciar')),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              ),
            ),
          ),
          AppSpacing.v16,
        ],
        if (widget.category.key == 'Ánimo') ...[
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final m in moodOptions)
                ChoiceChip(
                  label: Text(m),
                  selected: _mood == m,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _mood = m),
                ),
            ],
          ),
          AppSpacing.v16,
        ],
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: 'Nota (opcional)',
            helperStyle: TextStyle(color: _muted(dark)),
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        AppSpacing.v8,
        _primaryButton('Guardar', _canSave ? _save : null, busy: _busy),
      ],
    );
  }
}

// ── Hito de crecimiento ─────────────────────────────────────────────────────

Future<bool> showMilestoneSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> children,
  String? childId,
}) async {
  final ok = await _showSheet<bool>(
    context,
    _MilestoneSheet(children: children, childId: childId),
  );
  return ok == true;
}

class _MilestoneSheet extends StatefulWidget {
  final List<Map<String, dynamic>> children;
  final String? childId;
  const _MilestoneSheet({required this.children, this.childId});
  @override
  State<_MilestoneSheet> createState() => _MilestoneSheetState();
}

class _MilestoneSheetState extends State<_MilestoneSheet> {
  final _custom = TextEditingController();
  String? _picked;
  late String? _childId = widget.childId ??
      (widget.children.isEmpty ? null : widget.children.first['id'] as String);
  bool _busy = false;

  String get _text => _custom.text.trim().isNotEmpty ? _custom.text.trim() : (_picked ?? '');

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_text.isEmpty || _childId == null) return;
    setState(() => _busy = true);
    final ok = await familyService.createDiaryPost(
      content: buildDiaryContent(
        milestoneTag,
        _text,
        childName: _childName(widget.children, _childId),
      ),
      authorName: authService.currentUser?.displayName ?? 'Usuario',
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
      _toast(context, 'No se pudo guardar. Intenta de nuevo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Nuevo hito',
      subtitle: 'Un momento que quieren recordar. Cada niño/a avanza a su ritmo.',
      children: [
        _ChildPicker(
          children: widget.children,
          selectedId: _childId,
          onChanged: (id) => setState(() => _childId = id),
        ),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final m in milestoneOptions)
              ChoiceChip(
                label: Text(m),
                selected: _picked == m && _custom.text.trim().isEmpty,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => setState(() {
                  _picked = m;
                  _custom.clear();
                }),
              ),
          ],
        ),
        AppSpacing.v16,
        TextField(
          controller: _custom,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'O escribe otro hito',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        AppSpacing.v8,
        _primaryButton('Guardar hito', _text.isEmpty ? null : _save, busy: _busy),
      ],
    );
  }
}

// ── Tarjeta de salud del hijo/a ─────────────────────────────────────────────

class ChildHealthCard extends StatelessWidget {
  final String childName;
  final List<dynamic> allergies;
  final List<dynamic> vaccines;
  final List<dynamic> records;
  final VoidCallback? onTapAllergies;
  final VoidCallback? onTapVaccines;
  const ChildHealthCard({
    super.key,
    required this.childName,
    required this.allergies,
    required this.vaccines,
    required this.records,
    this.onTapAllergies,
    this.onTapVaccines,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final now = DateTime.now();
    final appt = nextAppointment(records, now);
    final upcoming = vaccines
        .where((v) => ((v as Map)['next_dose_date'] as String?)?.isNotEmpty == true)
        .length;
    final severe = allergies
        .where((a) => (a as Map)['severity'] == 'grave')
        .length;
    return Container(
      decoration: _cardDeco(dark),
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FamilyAvatar(
                variant: FamilyAvatarVariant.forChild(name: childName),
                radius: 22,
              ),
              AppSpacing.h12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      childName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppCustomIcon(
                          AppCustomIconId.hitoMedico,
                          size: 13,
                          color: _muted(dark),
                        ),
                        AppSpacing.h4,
                        Text(
                          'Tarjeta de salud',
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            color: _muted(dark),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (severe > 0)
                StatusBadge(
                  label: severe == 1 ? '1 alergia grave' : '$severe alergias graves',
                  tone: BadgeTone.danger,
                ),
            ],
          ),
          AppSpacing.v16,
          Row(
            children: [
              Expanded(
                child: _HealthStat(
                  icon: PhosphorIconsRegular.warning,
                  label: 'Alergias',
                  value: allergies.isEmpty ? 'Sin registrar' : '${allergies.length}',
                  onTap: onTapAllergies,
                ),
              ),
              AppSpacing.h8,
              Expanded(
                child: _HealthStat(
                  icon: PhosphorIconsRegular.syringe,
                  label: 'Vacunas',
                  value: vaccines.isEmpty
                      ? 'Sin registrar'
                      : upcoming > 0
                          ? '${vaccines.length} · $upcoming próx.'
                          : '${vaccines.length}',
                  onTap: onTapVaccines,
                ),
              ),
            ],
          ),
          AppSpacing.v8,
          _HealthStat(
            icon: PhosphorIconsRegular.calendar,
            label: 'Próxima cita',
            value: appt == null
                ? 'Sin citas próximas'
                : '${cleanHealthTitle(appt['title'] as String? ?? '')} · ${dayLabel((appt['record_date'] as String).substring(0, 10), now)}',
          ),
        ],
      ),
    );
  }
}

class _HealthStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _HealthStat({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.br16,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadius.br16,
          border: Border.all(color: _line(dark)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            AppSpacing.h8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: _muted(dark),
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Atajos de registro (chips) ──────────────────────────────────────────────

class HealthQuickActions extends StatelessWidget {
  final VoidCallback onSymptom;
  final VoidCallback onAppointment;
  final VoidCallback onMedication;
  const HealthQuickActions({
    super.key,
    required this.onSymptom,
    required this.onAppointment,
    required this.onMedication,
  });

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData i, String l, VoidCallback f) => ActionChip(
      avatar: Icon(i, size: 18),
      label: Text(l),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: () {
        HapticFeedback.selectionClick();
        f();
      },
    );
    return Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        chip(PhosphorIconsRegular.thermometer, 'Registrar síntoma', onSymptom),
        chip(PhosphorIconsRegular.calendarCheck, 'Registrar cita', onAppointment),
        chip(PhosphorIconsRegular.pill, 'Registrar medicamento', onMedication),
      ],
    );
  }
}

// ── Historial de salud por fecha ────────────────────────────────────────────

class HealthHistory extends StatelessWidget {
  final List<dynamic> records;
  const HealthHistory({super.key, required this.records});

  static IconData iconFor(HealthKind k) => switch (k) {
    HealthKind.symptom => PhosphorIconsRegular.thermometer,
    HealthKind.medication => PhosphorIconsRegular.pill,
    HealthKind.appointment => PhosphorIconsRegular.calendar,
    HealthKind.prescription => PhosphorIconsRegular.receipt,
    HealthKind.diagnosis => PhosphorIconsRegular.firstAid,
    HealthKind.other => PhosphorIconsRegular.folderOpen,
  };

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final now = DateTime.now();
    final days = groupByDate(records);
    if (days.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: _cardDeco(dark),
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Text(
          'Aún no hay historial. Registra un síntoma, una cita o un medicamento y aparecerá aquí por fecha.',
          style: AppTypography.sans(
            fontSize: AppTypography.label14,
            color: _muted(dark),
            height: 1.4,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final d in days) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.s8,
              bottom: AppSpacing.s8,
            ),
            child: Text(
              dayLabel(d.date, now),
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: _muted(dark),
              ),
            ),
          ),
          Container(
            decoration: _cardDeco(dark),
            child: Column(
              children: [
                for (var i = 0; i < d.items.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: _line(dark)),
                  _HistoryRow(item: d.items[i], onSurface: onSurface),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final Color onSurface;
  const _HistoryRow({required this.item, required this.onSurface});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final kind = healthKindOf(item);
    final desc = item['description'] as String?;
    final doctor = item['doctor_name'] as String?;
    final sub = [
      if (doctor != null && doctor.isNotEmpty) doctor,
      if (desc != null && desc.isNotEmpty) desc,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(HealthHistory.iconFor(kind), size: 22, color: Theme.of(context).colorScheme.primary),
          AppSpacing.h12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cleanHealthTitle(item['title'] as String? ?? ''),
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: _muted(dark),
                    ),
                  ),
              ],
            ),
          ),
          AppSpacing.h8,
          StatusBadge(label: healthKindLabel(kind), tone: BadgeTone.neutral),
        ],
      ),
    );
  }
}

// ── Resumen de hoy (anillo) + categorias ────────────────────────────────────

class DailySummaryCard extends StatefulWidget {
  final DailySummary summary;
  final String? childName;
  final void Function(DailyCategory) onCategory;
  final VoidCallback onMilestone;
  const DailySummaryCard({
    super.key,
    required this.summary,
    this.childName,
    required this.onCategory,
    required this.onMilestone,
  });

  @override
  State<DailySummaryCard> createState() => _DailySummaryCardState();
}

class _DailySummaryCardState extends State<DailySummaryCard> {
  // Colapsada por defecto: un renglon; se expande para registrar categorias.
  bool _open = false;

  DailySummary get summary => widget.summary;
  String? get childName => widget.childName;
  void Function(DailyCategory) get onCategory => widget.onCategory;
  VoidCallback get onMilestone => widget.onMilestone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      decoration: _cardDeco(dark),
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                progress: summary.progress,
                label: '${summary.done.length}/${summary.total}',
              ),
              AppSpacing.h16,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumen de hoy',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      summary.done.isEmpty
                          ? 'Aún no hay registros hoy${childName == null ? '' : ' de $childName'}.'
                          : '${summary.done.length} de ${summary.total} categorías registradas'
                              '${summary.milestonesToday > 0 ? ' · ${summary.milestonesToday} hito${summary.milestonesToday == 1 ? '' : 's'}' : ''}.',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: _muted(dark),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('daily-summary-toggle'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: _open ? 'Ocultar categorías' : 'Registrar categorías',
                icon: Icon(
                  _open
                      ? PhosphorIconsRegular.caretUp
                      : PhosphorIconsRegular.caretDown,
                ),
                onPressed: () => setState(() => _open = !_open),
              ),
            ],
          ),
          if (_open) ...[
          AppSpacing.v16,
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final c in dailyCategories)
                ActionChip(
                  avatar: Icon(
                    summary.done.contains(c.key)
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsRegular.plusCircle,
                    size: 18,
                    color: summary.done.contains(c.key)
                        ? (dark ? AppTheme.secondaryDark : AppTheme.secondaryLight)
                        : null,
                  ),
                  label: Text(c.label),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onCategory(c);
                  },
                ),
              ActionChip(
                avatar: AppCustomIcon(
                  AppCustomIconId.hitoCrecimiento,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: const Text('Hito'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onMilestone();
                },
              ),
            ],
          ),
          ],
        ],
      ),
    );
  }
}

// ── Linea de tiempo de crecimiento ──────────────────────────────────────────

class GrowthTimeline extends StatelessWidget {
  final List<GrowthEvent> events;
  final String childName;
  const GrowthTimeline({super.key, required this.events, required this.childName});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final primary = Theme.of(context).colorScheme.primary;
    final now = DateTime.now();
    return Container(
      width: double.infinity,
      decoration: _cardDeco(dark),
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppCustomIcon(
                AppCustomIconId.hitoCrecimiento,
                size: 20,
                color: primary,
              ),
              AppSpacing.h8,
              Expanded(
                child: Text(
                  'Crecimiento de $childName',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                    color: onSurface,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.v12,
          if (events.isEmpty)
            Text(
              'Aún no hay medidas ni hitos. Registra el primero con el botón Hito.',
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                color: _muted(dark),
                height: 1.4,
              ),
            )
          else
            for (var i = 0; i < events.length && i < 12; i++)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: events[i].milestone ? primary : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(color: primary, width: 2),
                            ),
                          ),
                          if (i < events.length - 1 && i < 11)
                            Expanded(child: Container(width: 2, color: _line(dark))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              events[i].title,
                              style: AppTypography.sans(
                                fontSize: AppTypography.label14,
                                fontWeight: FontWeight.w600,
                                color: onSurface,
                              ),
                            ),
                            Text(
                              [
                                dayLabel(events[i].date, now),
                                if (events[i].detail != null) events[i].detail!,
                              ].join(' · '),
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                color: _muted(dark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

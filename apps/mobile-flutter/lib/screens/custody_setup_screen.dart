import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../models/custody_calendar.dart';
import '../theme/app_theme.dart';
import '../widgets/app_custom_icon.dart';
import '../widgets/app_illustration.dart';
import '../widgets/option_choice.dart';

class CustodySetupScreen extends StatefulWidget {
  final bool isChangeRequest;

  /// Si viene, el patron elegido aplica solo a ese hijo (config.child_patterns) y
  /// se envia como solicitud de cambio sobre el regimen vigente.
  final String? childId;
  final String? childName;

  const CustodySetupScreen({super.key, this.isChangeRequest = false, this.childId, this.childName});

  @override
  State<CustodySetupScreen> createState() => _CustodySetupScreenState();
}

class _CustodySetupScreenState extends State<CustodySetupScreen> {
  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _error;

  String _selectedType = 'alternating_weeks';
  int _expenseSplitPctA = 50;
  String? _legalBasis;

  // alternating_weeks / 5_2_2_5
  DateTime _referenceDate = DateTime.now();

  // fixed_days
  final List<bool> _parentADays = List.filled(7, false);
  final List<bool> _parentBDays = List.filled(7, false);

  // custom
  final _descriptionController = TextEditingController();

  // Hora/lugar de intercambio (config.handover_time / handover_place), opcionales.
  String? _handoverTime;
  final _handoverPlaceController = TextEditingController();

  static const _templateIcons = <String, IconData>{
    'alternating_weeks': PhosphorIconsRegular.arrowsLeftRight,
    '2_2_3': PhosphorIconsRegular.columns,
    '3_4_4_3': PhosphorIconsRegular.columns,
    '5_2_2_5': PhosphorIconsRegular.repeat,
    'eow': PhosphorIconsRegular.sunHorizon,
    'fixed_days': PhosphorIconsRegular.calendar,
    'custom_cycle': PhosphorIconsRegular.sliders,
  };

  late final List<Map<String, dynamic>> _types = [
    for (final t in custodyTemplates)
      {'value': t.id, 'label': t.label, 'icon': _templateIcons[t.id] ?? PhosphorIconsRegular.repeat, 'desc': t.description},
    if (widget.childId == null) ...[
    {'value': 'custom', 'label': 'Acuerdo libre', 'icon': PhosphorIconsRegular.notePencil, 'desc': 'Se describe con palabras; no marca turnos en el calendario'},
    {'value': 'flexible', 'label': 'Sin Régimen Fijo', 'icon': PhosphorIconsRegular.infinity, 'desc': 'Flexible según necesidades del momento'},
    ],
  ];

  CustodyTemplate? get _template => templateById(_selectedType);
  String get _arrangementType => _template?.arrangementType ?? _selectedType;

  // ciclo editable del patron seleccionado (true = tu)
  List<bool>? _cycleDraft;
  String? _cycleFor;

  List<bool> get _cycle {
    if (_cycleFor != _selectedType) {
      _cycleFor = _selectedType;
      _cycleDraft = List<bool>.from(_template?.cycle ?? const <bool>[]);
    }
    return _cycleDraft!;
  }

  final _weekDayLabels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  final _legalBasisOptions = [
    {'value': null, 'label': 'No especificado'},
    {'value': 'judicial', 'label': 'Resolución judicial'},
    {'value': 'voluntary', 'label': 'Acuerdo voluntario'},
    {'value': 'informal', 'label': 'Acuerdo informal'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.isChangeRequest && widget.childId == null) _preloadHandover();
  }

  Future<void> _preloadHandover() async {
    final raw = await familyService.fetchCustody();
    final arr = (raw?['arrangement'] as Map<String, dynamic>?) ?? raw;
    if (!mounted || arr == null) return;
    setState(() {
      _handoverTime = handoverTimeOf(arr);
      if (_handoverPlaceController.text.isEmpty) {
        _handoverPlaceController.text = handoverPlaceOf(arr) ?? '';
      }
    });
  }

  @override
  void dispose() {
    _handoverPlaceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildConfig() {
    final userId = familyService.currentUserId;
    final tpl = _template;
    if (tpl != null && tpl.id != 'fixed_days') {
      return configForTemplate(tpl, userId: userId, reference: _referenceDate, customCycle: _cycle);
    }
    switch (_selectedType) {
      case 'fixed_days':
        final aDays = <int>[];
        final bDays = <int>[];
        for (int i = 0; i < 7; i++) {
          if (_parentADays[i]) aDays.add(i + 1);
          if (_parentBDays[i]) bDays.add(i + 1);
        }
        return {'parent_a_days': aDays, 'parent_b_days': bDays};
      case 'custom':
        return {'description': _descriptionController.text.trim()};
      default:
        return {};
    }
  }

  bool _validateConfig() {
    if (_selectedType == 'fixed_days') {
      final aDays = _parentADays.where((d) => d).length;
      final bDays = _parentBDays.where((d) => d).length;
      if (aDays == 0 && bDays == 0) {
        HapticFeedback.selectionClick();
        setState(() => _error = 'Selecciona al menos un día para cada progenitor');
        return false;
      }
      // check no overlap
      for (int i = 0; i < 7; i++) {
        if (_parentADays[i] && _parentBDays[i]) {
          HapticFeedback.selectionClick();
          setState(() => _error = 'Un día no puede pertenecer a ambos progenitores');
          return false;
        }
      }
    }
    setState(() => _error = null);
    return true;
  }

  Future<void> _submit() async {
    if (!_validateConfig()) return;
    HapticFeedback.lightImpact();
    setState(() { _isSubmitting = true; _error = null; });
    try {
      if (widget.childId != null) {
        await _submitForChild();
        HapticFeedback.mediumImpact();
        setState(() { _submitted = true; _isSubmitting = false; });
        return;
      }
      final config = withHandover(
        _buildConfig(),
        time: _handoverTime,
        place: _handoverPlaceController.text,
      );
      await familyService.proposeCustody(
        arrangementType: _arrangementType,
        config: config,
        expenseSplitPctA: _expenseSplitPctA,
        legalBasis: _legalBasis,
        isChangeRequest: widget.isChangeRequest,
      );
      HapticFeedback.mediumImpact();
      setState(() { _submitted = true; _isSubmitting = false; });
    } catch (e) {
      HapticFeedback.selectionClick();
      final msg = e.toString().contains('already_exists')
          ? 'Ya existe un acuerdo activo o pendiente'
          : 'Error al enviar. Intenta de nuevo.';
      setState(() { _error = msg; _isSubmitting = false; });
    }
  }

  /// Regimen por hijo: se agrega child_patterns[hijo] al regimen vigente y se pide el cambio.
  Future<void> _submitForChild() async {
    final raw = await familyService.fetchCustody();
    final arr = (raw?['arrangement'] as Map<String, dynamic>?) ?? raw;
    if (arr == null || arr['status'] != 'active') throw Exception('no_active_arrangement');
    final tpl = _template!;
    final aDays = [for (var i = 0; i < 7; i++) if (_parentADays[i]) i + 1];
    final pattern = childPatternForTemplate(
      tpl,
      reference: _referenceDate,
      customCycle: tpl.id == 'fixed_days' ? null : _cycle,
      aDays: aDays,
    );
    final cfg = Map<String, dynamic>.from(arr['config'] as Map);
    await familyService.proposeCustody(
      arrangementType: (arr['arrangement_type'] ?? arr['arrangementType']).toString(),
      config: configWithChildPattern(cfg, widget.childId!, pattern),
      expenseSplitPctA: (arr['expense_split_pct_a'] as num?)?.toInt() ?? _expenseSplitPctA,
      legalBasis: arr['legal_basis']?.toString(),
      isChangeRequest: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCustomIcon(
              AppCustomIconId.custodia,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.childId != null
                    ? 'Régimen de ${widget.childName ?? 'hijo/a'}'
                    : widget.isChangeRequest
                        ? 'Solicitar cambio de régimen'
                        : 'Régimen de Custodia',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: _submitted ? _buildSuccess(theme) : _buildStepper(theme),
      ),
    );
  }

  Widget _buildSuccess(ThemeData theme) {
    return Center(
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0.85, end: 1.0),
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsFill.sealCheck,
                  color: theme.colorScheme.primary,
                  size: 56,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                widget.isChangeRequest ? 'Cambio solicitado' : 'Propuesta enviada',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Paz mental y certidumbre familiar: tu co-progenitor/a recibirá la notificación para revisar los términos acordados.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.of(context).pop(true);
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(200, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                ),
                icon: const Icon(PhosphorIconsRegular.house),
                label: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepper(ThemeData theme) {
    return Stepper(
      currentStep: _currentStep,
      onStepContinue: () {
        if (_currentStep == 1 && !_validateConfig()) return;
        HapticFeedback.lightImpact();
        if (_currentStep < 2) {
          setState(() => _currentStep++);
        } else {
          _submit();
        }
      },
      onStepCancel: () {
        HapticFeedback.lightImpact();
        if (_currentStep > 0) {
          setState(() => _currentStep--);
        } else {
          Navigator.of(context).pop();
        }
      },
      controlsBuilder: (context, details) => _buildStepControls(context, details, theme),
      steps: [
        Step(
          title: const Text('Tipo de custodia'),
          isActive: _currentStep >= 0,
          state: _currentStep > 0 ? StepState.complete : StepState.indexed,
          content: _buildTypeSelector(theme),
        ),
        Step(
          title: const Text('Configuración'),
          isActive: _currentStep >= 1,
          state: _currentStep > 1 ? StepState.complete : StepState.indexed,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildConfigForm(theme),
              if (widget.childId == null) _buildHandoverFields(theme),
            ],
          ),
        ),
        Step(
          title: const Text('Confirmar'),
          isActive: _currentStep >= 2,
          content: _buildConfirmStep(theme),
        ),
      ],
    );
  }

  Widget _buildStepControls(BuildContext context, ControlsDetails details, ThemeData theme) {
    final isLast = _currentStep == 2;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
                borderRadius: AppRadius.br12,
                border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.info, size: 18, color: theme.colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error, fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _isSubmitting ? null : details.onStepContinue,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(isLast ? 'Enviar propuesta' : 'Continuar'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: details.onStepCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(80, 48),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
                ),
                child: const Text('Atrás'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelector(ThemeData theme) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: AppIllustration(
            AppIllustrations.customTwoHomes,
            height: 92,
          ),
        ),
        ..._types.map((t) {
        final val = t['value'] as String;
        final isSelected = _selectedType == val;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedType = val;
                  if (val == 'eow') {
                    var d = DateTime.now();
                    while (d.weekday != DateTime.friday) {
                      d = d.add(const Duration(days: 1));
                    }
                    _referenceDate = d;
                  }
                });
              },
              borderRadius: AppRadius.br16,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer.withValues(alpha: 0.22)
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: AppRadius.br16,
                  border: Border.all(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                    width: isSelected ? 1.8 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.primary.withValues(alpha: 0.15)
                            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        t['icon'] as IconData,
                        color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t['label'] as String,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSelected ? theme.colorScheme.primary : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t['desc'] as String,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      isSelected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
      ],
    );
  }

  Widget _buildHandoverFields(ThemeData theme) {
    return Column(
      key: const Key('custody-handover-fields'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text('Intercambio (opcional)', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('custody-handover-time'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
              onPressed: () async {
                final init = isValidHandoverTime(_handoverTime)
                    ? TimeOfDay(
                        hour: int.parse(_handoverTime!.substring(0, 2)),
                        minute: int.parse(_handoverTime!.substring(3, 5)),
                      )
                    : const TimeOfDay(hour: 18, minute: 0);
                final picked = await showTimePicker(
                  context: context,
                  initialTime: init,
                  helpText: 'Hora del intercambio',
                  builder: (ctx, child) => MediaQuery(
                    data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
                    child: child!,
                  ),
                );
                if (picked != null) {
                  setState(() {
                    _handoverTime =
                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  });
                }
              },
              icon: const Icon(PhosphorIconsRegular.clock, size: 18),
              label: Text(_handoverTime ?? 'Hora'),
            ),
            if (_handoverTime != null)
              TextButton(
                key: const Key('custody-handover-time-clear'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                onPressed: () => setState(() => _handoverTime = null),
                child: const Text('Quitar'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('custody-handover-place'),
          controller: _handoverPlaceController,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Lugar (opcional)',
            hintText: 'Ej. Escuela, casa de la abuela',
          ),
        ),
      ],
    );
  }

  Widget _buildConfigForm(ThemeData theme) {
    switch (_selectedType) {
      case 'alternating_weeks':
      case '2_2_3':
      case '3_4_4_3':
      case '5_2_2_5':
      case 'eow':
      case 'custom_cycle':
        return _buildDatePickerConfig(theme);
      case 'fixed_days':
        return _buildFixedDaysConfig(theme);
      case 'custom':
        return _buildCustomConfig(theme);
      default:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Sin configuración adicional requerida.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        );
    }
  }

  Widget _buildDatePickerConfig(ThemeData theme) {
    final isEow = _selectedType == 'eow';
    final editable = _selectedType == 'custom_cycle';
    final cycle = _cycle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEow ? 'Primer viernes con fin de semana contigo' : 'Primer día del ciclo (día 1)',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _referenceDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
              helpText: isEow ? 'Elige el viernes' : 'Elige el día 1 del ciclo',
            );
            if (picked != null) setState(() => _referenceDate = picked);
          },
          icon: const Icon(PhosphorIconsRegular.calendar, size: 18),
          label: Text(ymd(_referenceDate)),
        ),
        const SizedBox(height: 16),
        Text(
          editable ? 'Toca cada día para cambiar de quién es' : 'Así se reparte el ciclo',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        _buildCycleGrid(theme, cycle, editable),
        const SizedBox(height: 8),
        Text(
          'El ciclo de ${cycle.length} días se repite desde la fecha elegida. Tú: ${cycle.where((c) => c).length} días · Otro progenitor: ${cycle.where((c) => !c).length} días.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildCycleGrid(ThemeData theme, List<bool> cycle, bool editable) {
    final primary = theme.colorScheme.primary;
    final other = theme.colorScheme.secondary;
    return Column(
      children: [
        for (var row = 0; row < (cycle.length / 7).ceil(); row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: row * 7 + c >= cycle.length
                        ? const SizedBox(height: 48)
                        : _cycleCell(theme, row * 7 + c, cycle[row * 7 + c], editable, primary, other),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cycleCell(ThemeData theme, int i, bool mine, bool editable, Color primary, Color other) {
    return Semantics(
      button: editable,
      label: 'Día ${i + 1}: ${mine ? "contigo" : "otro progenitor"}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadius.br12,
        onTap: editable
            ? () {
                HapticFeedback.selectionClick();
                setState(() => _cycle[i] = !_cycle[i]);
              }
            : null,
        child: Container(
          height: 48,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: mine ? primary : other.withValues(alpha: 0.14),
            borderRadius: AppRadius.br12,
            border: mine ? null : Border.all(color: other, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${i + 1}',
                style: TextStyle(
                  fontSize: 12,
                  color: mine ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                mine ? 'Tú' : 'Otro',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: mine ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFixedDaysConfig(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Días del Progenitor A (tú)', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _buildDaySelector(_parentADays, theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text('Días del Progenitor B', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _buildDaySelector(_parentBDays, theme.colorScheme.secondary),
      ],
    );
  }

  Widget _buildDaySelector(List<bool> days, Color color) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(7, (i) {
        return FilterChip(
          label: Text(_weekDayLabels[i]),
          selected: days[i],
          selectedColor: color.withValues(alpha: 0.22),
          checkmarkColor: color,
          visualDensity: const VisualDensity(horizontal: 1, vertical: 1),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
          onSelected: (val) {
            HapticFeedback.selectionClick();
            setState(() => days[i] = val);
          },
        );
      }),
    );
  }

  Widget _buildCustomConfig(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Descripción del acuerdo', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        TextField(
          controller: _descriptionController,
          maxLines: 4,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Describe el acuerdo o particularidades acordadas...',
            border: OutlineInputBorder(borderRadius: AppRadius.br12),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmStep(ThemeData theme) {
    final typeLabel = (_types.firstWhere((t) => t['value'] == _selectedType)['label'] as String);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: AppRadius.br16,
            border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              _buildSummaryRow('Tipo de acuerdo', typeLabel, theme),
              const SizedBox(height: 8),
              _buildSummaryRow('Paz familiar', 'Notificación sin hostilidad', theme),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OptionChoice<String?>(
          label: 'Base legal del acuerdo',
          value: _legalBasis,
          options: [
            for (final opt in _legalBasisOptions)
              OptionChoiceItem<String?>(opt['value'], opt['label']!),
          ],
          onChanged: (val) {
            HapticFeedback.selectionClick();
            setState(() => _legalBasis = val);
          },
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('División de gastos', style: theme.textTheme.labelLarge),
            Text(
              '$_expenseSplitPctA% tú · ${100 - _expenseSplitPctA}% co-progenitor',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Barra visual proporcional de división de gastos
        ClipRRect(
          borderRadius: AppRadius.br12,
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                Expanded(
                  flex: _expenseSplitPctA,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    color: theme.colorScheme.primary,
                  ),
                ),
                Expanded(
                  flex: 100 - _expenseSplitPctA,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Accesos rápidos (presets)
        Row(
          children: [
            _buildSplitChip(50, '50/50 Equitativo', theme),
            const SizedBox(width: 8),
            _buildSplitChip(60, '60/40', theme),
            const SizedBox(width: 8),
            _buildSplitChip(70, '70/30', theme),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
          ),
          child: Slider(
            value: _expenseSplitPctA.toDouble(),
            min: 1,
            max: 99,
            divisions: 98,
            label: '$_expenseSplitPctA%',
            onChanged: (val) {
              final rounded = val.round();
              if (rounded != _expenseSplitPctA) {
                if (rounded % 5 == 0) HapticFeedback.selectionClick();
                setState(() => _expenseSplitPctA = rounded);
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: AppRadius.br12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(PhosphorIconsRegular.shield, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isChangeRequest
                      ? 'Tu co-progenitor/a recibirá una notificación clara para aprobar o revisar este cambio.'
                      : 'Tu co-progenitor/a recibirá una notificación para validar el acuerdo y coordinar sin fricción.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSplitChip(int pctA, String label, ThemeData theme) {
    final isSelected = _expenseSplitPctA == pctA;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          HapticFeedback.selectionClick();
          setState(() => _expenseSplitPctA = pctA);
        }
      },
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }

  Widget _buildSummaryRow(String label, String value, ThemeData theme) {
    return Row(
      children: [
        Text('$label: ', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

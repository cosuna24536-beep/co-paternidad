import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';

class CustodySetupScreen extends StatefulWidget {
  final bool isChangeRequest;

  const CustodySetupScreen({super.key, this.isChangeRequest = false});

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

  final _types = [
    {'value': 'alternating_weeks', 'label': 'Semanas Alternas', 'icon': Icons.swap_horiz, 'desc': 'Una semana con cada progenitor, alternando'},
    {'value': 'fixed_days', 'label': 'Días Fijos', 'icon': Icons.calendar_today, 'desc': 'Días específicos de la semana para cada progenitor'},
    {'value': '5_2_2_5', 'label': 'Régimen 5-2-2-5', 'icon': Icons.repeat, 'desc': 'Ciclo de 14 días: 5-2-2-5 con cada progenitor'},
    {'value': 'custom', 'label': 'Personalizado', 'icon': Icons.edit_note, 'desc': 'Acuerdo libre entre los progenitores'},
    {'value': 'flexible', 'label': 'Sin Régimen Fijo', 'icon': Icons.all_inclusive, 'desc': 'Flexible según necesidades del momento'},
  ];

  final _weekDayLabels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  final _legalBasisOptions = [
    {'value': null, 'label': 'No especificado'},
    {'value': 'judicial', 'label': 'Resolución judicial'},
    {'value': 'voluntary', 'label': 'Acuerdo voluntario'},
    {'value': 'informal', 'label': 'Acuerdo informal'},
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildConfig() {
    final userId = familyService.currentUserId;
    switch (_selectedType) {
      case 'alternating_weeks':
      case '5_2_2_5':
        return {
          'reference_date': _referenceDate.toIso8601String().split('T').first,
          'parent_a_user_id': userId,
        };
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
      final config = _buildConfig();
      await familyService.proposeCustody(
        arrangementType: _selectedType,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isChangeRequest ? 'Solicitar Cambio' : 'Régimen de Custodia'),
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
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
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
                  Icons.verified_rounded,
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.home_outlined),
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
          content: _buildConfigForm(theme),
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
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: theme.colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error, fontSize: 13, fontWeight: FontWeight.w500),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      children: _types.map((t) {
        final val = t['value'] as String;
        final isSelected = _selectedType == val;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() { _selectedType = val; });
              },
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer.withValues(alpha: 0.22)
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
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
                        borderRadius: BorderRadius.circular(10),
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
                          const SizedBox(height: 2),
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
                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildConfigForm(ThemeData theme) {
    switch (_selectedType) {
      case 'alternating_weeks':
      case '5_2_2_5':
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fecha de referencia (inicio del ciclo)', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _referenceDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
              helpText: 'Selecciona el primer lunes del ciclo',
            );
            if (picked != null) setState(() => _referenceDate = picked);
          },
          icon: const Icon(Icons.calendar_today, size: 18),
          label: Text(_referenceDate.toIso8601String().split('T').first),
        ),
        const SizedBox(height: 8),
        Text(
          'Esta fecha debe ser un lunes. Será el día 1 del ciclo.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
            borderRadius: BorderRadius.circular(14),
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
        const SizedBox(height: 18),
        Text('Base legal del acuerdo', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: _legalBasis,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          items: _legalBasisOptions.map((opt) => DropdownMenuItem<String?>(
            value: opt['value'],
            child: Text(opt['label']!),
          )).toList(),
          onChanged: (val) {
            HapticFeedback.selectionClick();
            setState(() => _legalBasis = val);
          },
        ),
        const SizedBox(height: 20),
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
        const SizedBox(height: 10),
        // Barra visual proporcional de división de gastos
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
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
        const SizedBox(height: 10),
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
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, size: 18, color: theme.colorScheme.primary),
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
      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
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

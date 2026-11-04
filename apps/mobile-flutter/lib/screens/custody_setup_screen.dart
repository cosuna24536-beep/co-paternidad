import 'package:flutter/material.dart';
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
        setState(() => _error = 'Selecciona al menos un día para cada progenitor');
        return false;
      }
      // check no overlap
      for (int i = 0; i < 7; i++) {
        if (_parentADays[i] && _parentBDays[i]) {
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
      setState(() { _submitted = true; _isSubmitting = false; });
    } catch (e) {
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
        title: Text(widget.isChangeRequest ? 'Solicitar Cambio' : 'Configurar Custodia'),
        centerTitle: true,
      ),
      body: _submitted ? _buildSuccess(theme) : _buildStepper(theme),
    );
  }

  Widget _buildSuccess(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, color: theme.colorScheme.primary, size: 72),
            const SizedBox(height: 24),
            Text(
              widget.isChangeRequest ? 'Cambio solicitado' : 'Propuesta enviada',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Esperando confirmación de tu co-progenitor/a.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Volver al inicio'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepper(ThemeData theme) {
    return Stepper(
      currentStep: _currentStep,
      onStepContinue: () {
        if (_currentStep == 1 && !_validateConfig()) return;
        if (_currentStep < 2) {
          setState(() => _currentStep++);
        } else {
          _submit();
        }
      },
      onStepCancel: () {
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
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null) ...[
            Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 13)),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              FilledButton(
                onPressed: _isSubmitting ? null : details.onStepContinue,
                child: _isSubmitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(isLast ? 'Enviar propuesta' : 'Continuar'),
              ),
              const SizedBox(width: 12),
              TextButton(onPressed: details.onStepCancel, child: const Text('Atrás')),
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
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? theme.colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: ListTile(
            leading: Icon(t['icon'] as IconData, color: isSelected ? theme.colorScheme.primary : null),
            title: Text(t['label'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t['desc'] as String, style: const TextStyle(fontSize: 12)),
            selected: isSelected,
            onTap: () => setState(() { _selectedType = val; }),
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
      children: List.generate(7, (i) {
        return FilterChip(
          label: Text(_weekDayLabels[i]),
          selected: days[i],
          selectedColor: color.withValues(alpha: 0.2),
          checkmarkColor: color,
          onSelected: (val) {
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
          decoration: const InputDecoration(
            hintText: 'Describe el acuerdo de custodia...',
            border: OutlineInputBorder(),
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
        _buildSummaryRow('Tipo', typeLabel, theme),
        const SizedBox(height: 16),
        Text('Base legal', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: _legalBasis,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: _legalBasisOptions.map((opt) => DropdownMenuItem<String?>(
            value: opt['value'],
            child: Text(opt['label']!),
          )).toList(),
          onChanged: (val) => setState(() => _legalBasis = val),
        ),
        const SizedBox(height: 16),
        Text('División de gastos', style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          '$_expenseSplitPctA% tú — ${100 - _expenseSplitPctA}% co-progenitor/a',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
        ),
        Slider(
          value: _expenseSplitPctA.toDouble(),
          min: 1,
          max: 99,
          divisions: 98,
          label: '$_expenseSplitPctA%',
          onChanged: (val) => setState(() => _expenseSplitPctA = val.round()),
        ),
        const SizedBox(height: 8),
        Text(
          widget.isChangeRequest
              ? 'Tu co-progenitor/a recibirá una notificación para aprobar o rechazar este cambio.'
              : 'Tu co-progenitor/a recibirá una notificación para confirmar este acuerdo.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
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

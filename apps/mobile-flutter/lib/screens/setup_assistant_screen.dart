import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/personalization_service.dart';
import '../theme/app_theme.dart';
import '../widgets/child_form_sheet.dart';
import 'custody_setup_screen.dart';
import 'main_screen.dart';

/// Asistente post-registro: preguntas de personalizacion (omitibles), hijo/a
/// y custodia. Todo se puede omitir. El plan vive solo en el paywall.
/// Las respuestas se guardan solo en local (ver PersonalizationService).
class SetupAssistantScreen extends StatefulWidget {
  const SetupAssistantScreen({super.key});

  @override
  State<SetupAssistantScreen> createState() => _SetupAssistantScreenState();
}

class _SetupAssistantScreenState extends State<SetupAssistantScreen> {
  static const int _totalSteps = 3;
  int _step = 0;
  bool _busy = false;
  String? _error;
  String? _childName; // hijo/a ya registrado
  bool _custodyDone = false;
  final _nameController = TextEditingController();
  DateTime? _birthDate;
  UserRole? _role;
  int? _kids;
  FirstGoal? _goal;
  int _extraChildren = 0;

  @override
  void initState() {
    super.initState();
    _loadChild();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadChild() async {
    final children = await familyService.fetchChildren();
    if (!mounted || children.isEmpty) return;
    setState(() => _childName = children.first['displayName'] as String?);
  }

  void _goToApp() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  String? get _userId => authService.currentUser?.id;

  Future<void> _savePersonalization() async {
    await personalizationService.save(
      Personalization(role: _role, childrenCount: _kids, goal: _goal),
      userId: _userId,
    );
    await personalizationService.markStepDone(userId: _userId);
  }

  Future<void> _skipPersonalization() async {
    HapticFeedback.lightImpact();
    await personalizationService.markStepDone(userId: _userId);
    if (mounted) setState(() => _step++);
  }

  Future<void> _addAnotherChild() async {
    final result = await showChildFormSheet(context);
    if (result == null || !mounted) return;
    final id = await familyService.createChild(
      result.displayName,
      birthDate: result.birthDate,
    );
    if (!mounted) return;
    setState(() {
      if (id != null) {
        _extraChildren++;
        _error = null;
      } else {
        _error = 'No se pudo registrar al hijo/a. Intenta de nuevo.';
      }
    });
  }

  Future<void> _next() async {
    HapticFeedback.lightImpact();
    if (_step == 0) await _savePersonalization();
    if (!mounted) return;
    if (_step == 1 && _childName == null) {
      final name = _nameController.text.trim();
      if (name.isNotEmpty) {
        setState(() {
          _busy = true;
          _error = null;
        });
        final id = await familyService.createChild(
          name,
          birthDate: _birthDate == null ? null : formatYmd(_birthDate!),
        );
        if (!mounted) return;
        if (id == null) {
          setState(() {
            _busy = false;
            _error = 'No se pudo registrar al hijo/a. Intenta de nuevo.';
          });
          return;
        }
        setState(() {
          _busy = false;
          _childName = name;
        });
      }
    }
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      _goToApp();
    }
  }

  Future<void> _openCustody() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CustodySetupScreen()),
    );
    if (done == true && mounted) setState(() => _custodyDone = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      tooltip: 'Paso anterior',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(PhosphorIconsRegular.arrowLeft),
                      onPressed: () => setState(() => _step--),
                    ),
                  Expanded(
                    child: Text(
                      'Paso ${_step + 1} de $_totalSteps',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.v8,
              ClipRRect(
                borderRadius: AppRadius.br12,
                child: LinearProgressIndicator(
                  value: (_step + 1) / _totalSteps,
                  minHeight: 6,
                  backgroundColor: isDark
                      ? AppTheme.outlineDark
                      : AppTheme.outlineLight,
                ),
              ),
              AppSpacing.v24,
              Expanded(
                child: SingleChildScrollView(
                  child: switch (_step) {
                    0 => _personalizationStep(theme, muted),
                    1 => _childStep(theme, muted),
                    _ => _custodyStep(theme, muted),
                  },
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Text(
                    _error!,
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: AppTheme.errorColor,
                    ),
                  ),
                ),
              if (_step < _totalSteps - 1) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(44, 48),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                  ),
                  onPressed: _busy ? null : _next,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Continuar'),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: _busy
                      ? null
                      : _step == 0
                      ? _skipPersonalization
                      : () => setState(() {
                          _error = null;
                          _step++;
                        }),
                  child: Text(_step == 0 ? 'Omitir' : 'Omitir este paso'),
                ),
              ] else
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(44, 48),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                  ),
                  onPressed: _goToApp,
                  child: Text(_custodyDone ? 'Entrar a la app' : 'Omitir y entrar'),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _title(String t, String sub, Color muted) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        t,
        style: AppTypography.sans(
          fontSize: AppTypography.headline28,
          fontWeight: FontWeight.w700,
        ),
      ),
      AppSpacing.v8,
      Text(
        sub,
        style: AppTypography.sans(
          fontSize: AppTypography.body16,
          color: muted,
          height: 1.4,
        ),
      ),
      AppSpacing.v24,
    ],
  );

  Widget _choice<T>({
    required T value,
    required T? groupValue,
    required String label,
    required ValueChanged<T?> onChanged,
  }) {
    final selected = value == groupValue;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      labelPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s8,
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        // Tocar de nuevo la opcion elegida la deselecciona (sigue siendo omitible).
        onChanged(selected ? null : value);
      },
    );
  }

  Widget _question(String text, Widget options, Color muted) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: AppTypography.sans(
            fontSize: AppTypography.body16,
            fontWeight: FontWeight.w600,
          ),
        ),
        AppSpacing.v8,
        options,
      ],
    ),
  );

  Widget _personalizationStep(ThemeData theme, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Cuéntanos un poco',
          'Son 3 preguntas opcionales para ordenar primero lo que más te importa.',
          muted,
        ),
        _question(
          '¿Eres mamá, papá u otro familiar?',
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final e in const {
                UserRole.mama: 'Mamá',
                UserRole.papa: 'Papá',
                UserRole.otro: 'Otro familiar',
              }.entries)
                _choice<UserRole>(
                  value: e.key,
                  groupValue: _role,
                  label: e.value,
                  onChanged: (v) => setState(() => _role = v),
                ),
            ],
          ),
          muted,
        ),
        _question(
          '¿Cuántos hijos/as van a compartir?',
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final e in const {1: '1', 2: '2', 3: '3 o más'}.entries)
                _choice<int>(
                  value: e.key,
                  groupValue: _kids,
                  label: e.value,
                  onChanged: (v) => setState(() => _kids = v),
                ),
            ],
          ),
          muted,
        ),
        _question(
          '¿Qué quieres ordenar primero?',
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final e in const {
                FirstGoal.custodia: 'Custodia',
                FirstGoal.gastos: 'Gastos',
                FirstGoal.comunicacion: 'Comunicación',
              }.entries)
                _choice<FirstGoal>(
                  value: e.key,
                  groupValue: _goal,
                  label: e.value,
                  onChanged: (v) => setState(() => _goal = v),
                ),
            ],
          ),
          muted,
        ),
      ],
    );
  }

  Widget _childStep(ThemeData theme, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Tu hijo/a',
          'Los gastos, el calendario y el diario se organizan alrededor de él o ella.',
          muted,
        ),
        if (_childName != null)
          ListTile(
            minTileHeight: 56,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br16,
              side: BorderSide(color: theme.colorScheme.primary),
            ),
            leading: Icon(PhosphorIconsFill.checkCircle, color: theme.colorScheme.primary),
            title: Text('$_childName ya está registrado/a'),
          ),
        if (_childName != null && _kids != null && _kids! >= 2) ...[
          AppSpacing.v12,
          // Invitacion opcional: no bloquea ni es obligatoria.
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 48),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            ),
            onPressed: _addAnotherChild,
            icon: const Icon(PhosphorIconsRegular.plus),
            label: Text(
              _extraChildren == 0
                  ? 'Registrar al segundo hijo/a (opcional)'
                  : 'Registrar otro hijo/a (opcional)',
            ),
          ),
          if (_extraChildren > 0)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: Text(
                '$_extraChildren más registrado/a${_extraChildren == 1 ? '' : 's'}.',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: muted,
                ),
              ),
            ),
        ],
        if (_childName == null) ...[
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre del hijo/a'),
          ),
          AppSpacing.v16,
          ChildBirthDateField(
            value: _birthDate,
            onChanged: (d) => setState(() => _birthDate = d),
          ),
        ],
      ],
    );
  }

  Widget _custodyStep(ThemeData theme, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Custodia',
          'Define el esquema de convivencia. El otro progenitor lo revisa cuando se una.',
          muted,
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 48),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
          onPressed: _openCustody,
          icon: Icon(
            _custodyDone ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.calendarDots,
          ),
          label: Text(
            _custodyDone ? 'Propuesta enviada' : 'Configurar custodia',
          ),
        ),
      ],
    );
  }
}

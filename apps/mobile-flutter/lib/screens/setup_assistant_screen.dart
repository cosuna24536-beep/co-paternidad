import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import 'custody_setup_screen.dart';
import 'main_screen.dart';

/// Planes que se muestran en el asistente (sin precios; el cobro vive en el paywall).
const List<({String name, String summary})> kAssistantPlans = [
  (
    name: 'Gratis',
    summary: 'Para empezar, con límites mensuales (por ejemplo, en gastos).',
  ),
  (
    name: 'Familiar Esencial',
    summary: 'Gastos sin límite, reportes PDF y bitácora médica.',
  ),
  (
    name: 'Familiar Plus IA',
    summary: 'Todo Esencial, expediente para mediador y asistente de IA.',
  ),
];

/// Asistente post-registro: hijo/a, custodia y plan. Todo se puede omitir.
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

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 5),
      firstDate: DateTime(now.year - 25),
      lastDate: now,
      helpText: 'Fecha de nacimiento',
    );
    if (d != null) setState(() => _birthDate = d);
  }

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _next() async {
    HapticFeedback.lightImpact();
    if (_step == 0 && _childName == null) {
      final name = _nameController.text.trim();
      if (name.isNotEmpty) {
        setState(() {
          _busy = true;
          _error = null;
        });
        final id = await familyService.createChild(
          name,
          birthDate: _birthDate == null ? null : _ymd(_birthDate!),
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
    return Scaffold(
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
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: _goToApp,
                    child: const Text('Omitir todo'),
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
                    0 => _childStep(theme, muted),
                    1 => _custodyStep(theme, muted),
                    _ => _planStep(theme, muted, isDark),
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
                      : () => setState(() {
                          _error = null;
                          _step++;
                        }),
                  child: const Text('Omitir este paso'),
                ),
              ] else ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(44, 48),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                  ),
                  onPressed: _goToApp,
                  child: const Text('Comienza gratis'),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: _goToApp,
                  child: const Text('Elegir después'),
                ),
              ],
            ],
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
          )
        else ...[
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre del hijo/a'),
          ),
          AppSpacing.v16,
          InkWell(
            borderRadius: AppRadius.br12,
            onTap: _pickBirthDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de nacimiento (opcional)',
                suffixIcon: Icon(PhosphorIconsRegular.calendar),
              ),
              child: Text(
                _birthDate == null ? 'Sin fecha' : _ymd(_birthDate!),
              ),
            ),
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
          'Define el esquema de convivencia. Tu co-padre/madre lo revisa cuando se una.',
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

  Widget _planStep(ThemeData theme, Color muted, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Tu plan',
          'Empieza gratis. Puedes cambiar de plan cuando quieras desde Ajustes.',
          muted,
        ),
        for (final p in kAssistantPlans)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.s12),
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
              borderRadius: AppRadius.br16,
              border: Border.all(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSpacing.v4,
                Text(
                  p.summary,
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

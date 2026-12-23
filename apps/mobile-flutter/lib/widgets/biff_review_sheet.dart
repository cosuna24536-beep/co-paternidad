import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_motion.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../demo/demo_mode.dart';
import '../models/biff_analyzer.dart';
import '../theme/app_theme.dart';
import 'app_custom_icon.dart';
import 'status_badge.dart';

BadgeTone toneBadgeFor(ToneLabel t) => switch (t) {
  ToneLabel.confrontativo => BadgeTone.danger,
  ToneLabel.tenso => BadgeTone.warning,
  ToneLabel.neutral => BadgeTone.neutral,
  ToneLabel.colaborativo => BadgeTone.success,
};

BadgeTone priorityBadgeFor(BiffPriority p) => switch (p) {
  BiffPriority.alta => BadgeTone.danger,
  BiffPriority.media => BadgeTone.warning,
  BiffPriority.baja => BadgeTone.neutral,
};

/// Flujo: Pegar mensaje -> Analisis -> Hallazgos -> Revisar -> Aplicar.
/// Devuelve el texto a aplicar al borrador, o null si se cancela.
Future<String?> showBiffReviewSheet(
  BuildContext context, {
  required String initialText,
  required BiffMode mode,
}) {
  return showModalBottomSheet<String>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.94,
      child: BiffReviewSheet(initialText: initialText, mode: mode),
    ),
  );
}

class BiffReviewSheet extends StatefulWidget {
  final String initialText;
  final BiffMode mode;
  const BiffReviewSheet({
    super.key,
    required this.initialText,
    required this.mode,
  });

  @override
  State<BiffReviewSheet> createState() => _BiffReviewSheetState();
}

class _BiffReviewSheetState extends State<BiffReviewSheet> {
  final _input = TextEditingController();
  BiffAnalysis? _analysis;
  final Set<int> _included = {};
  late BiffStyle _style;
  bool _showOriginal = false;
  bool? _thumbUp;

  @override
  void initState() {
    super.initState();
    _style = widget.mode.defaultStyle;
    _input.text = widget.initialText;
    if (widget.initialText.trim().isNotEmpty) _analyze();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _analyze() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    var a = analyzeMessage(text, mode: widget.mode);
    // Demo: las frases solo-aviso reciben un reemplazo suave con reglas
    // locales deterministas (fuera de demo no cambia nada).
    if (DemoMode.instance.active) {
      a = BiffAnalysis(
        text: a.text,
        findings: withSoftReplacements(a.findings),
        tone: a.tone,
        intensity: a.intensity,
        lengthNote: a.lengthNote,
      );
    }
    setState(() {
      _analysis = a;
      _included
        ..clear()
        ..addAll([
          for (var i = 0; i < a.findings.length; i++)
            if (a.findings[i].autoFixable) i,
        ]);
      _showOriginal = false;
      _thumbUp = null;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text?.trim() ?? '';
    if (t.isEmpty) return;
    _input.text = t;
    _analyze();
  }

  String get _suggestion {
    final a = _analysis!;
    final chosen = [
      for (var i = 0; i < a.findings.length; i++)
        if (_included.contains(i)) a.findings[i],
    ];
    return rewriteInStyle(applyFindings(a.text, chosen), _style);
  }

  void _nextStyle() {
    HapticFeedback.selectionClick();
    setState(() {
      _style = BiffStyle.values[(_style.index + 1) % BiffStyle.values.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final a = _analysis;
    return Material(
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24,
              AppSpacing.s16,
              AppSpacing.s8,
              AppSpacing.s8,
            ),
            child: Row(
              children: [
                AppCustomIcon(
                  AppCustomIconId.tonoMensaje,
                  size: 22,
                  color: theme.colorScheme.primary,
                ),
                AppSpacing.h8,
                Expanded(
                  child: Text(
                    'Revisar mensaje',
                    style: AppTypography.sans(
                      fontSize: AppTypography.title22,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'Cerrar',
                  icon: const Icon(PhosphorIconsRegular.x),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s8,
                AppSpacing.s24,
                AppSpacing.s16,
              ),
              children: a == null
                  ? _buildInput(theme, isDark)
                  : _buildResults(theme, isDark, a),
            ),
          ),
          if (a != null) _buildApplyBar(theme, isDark),
        ],
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s8),
    child: Text(
      text,
      style: AppTypography.sans(
        fontSize: AppTypography.label14,
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    ),
  );

  Color _muted(bool isDark) =>
      isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;

  Widget _card(bool isDark, Widget child) => Container(
    padding: const EdgeInsets.all(AppSpacing.s16),
    margin: const EdgeInsets.only(bottom: AppSpacing.s12),
    decoration: BoxDecoration(
      color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
      borderRadius: AppRadius.br16,
      border: Border.all(
        color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
      ),
    ),
    child: child,
  );

  List<Widget> _buildInput(ThemeData theme, bool isDark) => [
    Text(
      'Pega o escribe el mensaje que quieres enviar. Lo analizamos en tu teléfono y te mostramos qué frases conviene cambiar.',
      style: AppTypography.sans(
        fontSize: AppTypography.label14,
        color: _muted(isDark),
        height: 1.4,
      ),
    ),
    AppSpacing.v16,
    TextField(
      controller: _input,
      minLines: 5,
      maxLines: 10,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(hintText: 'Escribe o pega tu mensaje'),
    ),
    AppSpacing.v16,
    Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: _paste,
            icon: const Icon(PhosphorIconsRegular.clipboardText, size: 20),
            label: const Text('Pegar'),
          ),
        ),
        AppSpacing.h12,
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: _analyze,
            child: const Text('Analizar'),
          ),
        ),
      ],
    ),
  ];

  List<Widget> _buildResults(ThemeData theme, bool isDark, BiffAnalysis a) {
    final suggestion = _suggestion;
    final rescan = analyzeMessage(suggestion, mode: widget.mode);
    final unfixed = a.findings.where((f) => !f.autoFixable).length;
    return [
      _sectionTitle(theme, '1. Análisis'),
      _card(
        isDark,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(label: a.chipLabel, tone: toneBadgeFor(a.tone)),
                AppSpacing.h8,
                Expanded(
                  child: Text(
                    a.findings.isEmpty
                        ? 'No encontramos frases problemáticas.'
                        : '${a.findings.length} ${a.findings.length == 1 ? 'hallazgo' : 'hallazgos'}',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: _muted(isDark),
                    ),
                  ),
                ),
              ],
            ),
            if (a.isHostile) ...[
              AppSpacing.v8,
              Text(
                'Este mensaje suena hostil. Conviene revisarlo antes de enviarlo.',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  color: theme.colorScheme.onSurface,
                  height: 1.4,
                ),
              ),
            ],
            if (a.lengthNote != null) ...[
              AppSpacing.v8,
              Text(
                a.lengthNote!,
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  color: _muted(isDark),
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
      _sectionTitle(theme, '2. Hallazgos'),
      if (a.findings.isEmpty)
        _card(
          isDark,
          Text(
            'Tu mensaje se lee claro y respetuoso. Puedes enviarlo tal cual.',
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              color: theme.colorScheme.onSurface,
            ),
          ),
        )
      else
        for (var i = 0; i < a.findings.length; i++)
          _findingCard(theme, isDark, i, a.findings[i]),
      if (unfixed > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: Text(
            'Los hallazgos sin casilla requieren tus propias palabras: no los cambiamos para no alterar lo que quieres decir.',
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              color: _muted(isDark),
              height: 1.4,
            ),
          ),
        ),
      _sectionTitle(theme, '3. Revisar'),
      _card(
        isDark,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _showOriginal
                  ? 'Borrador original'
                  : 'Sugerencia de revisión ${_style.index + 1} de ${BiffStyle.values.length}',
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            AppSpacing.v12,
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final s in BiffStyle.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: s == _style,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() {
                      _style = s;
                      _showOriginal = false;
                    }),
                  ),
              ],
            ),
            AppSpacing.v12,
            DropdownButtonFormField<BiffStyle>(
              isExpanded: true,
              initialValue: _style,
              key: ValueKey(_style),
              decoration: const InputDecoration(labelText: 'Modificar tono'),
              items: [
                for (final s in BiffStyle.values)
                  DropdownMenuItem(value: s, child: Text(s.toneLabel)),
              ],
              onChanged: (s) {
                if (s != null) {
                  setState(() {
                    _style = s;
                    _showOriginal = false;
                  });
                }
              },
            ),
            AppSpacing.v12,
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                borderRadius: AppRadius.br12,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: Text(
                _showOriginal ? a.text : suggestion,
                style: AppTypography.sans(
                  fontSize: AppTypography.body16,
                  color: theme.colorScheme.onSurface,
                  height: 1.4,
                ),
              ),
            ),
            AppSpacing.v12,
            Row(
              children: [
                Text(
                  'Reescaneo:',
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    color: _muted(isDark),
                  ),
                ),
                AppSpacing.h8,
                StatusBadge(
                  label: rescan.chipLabel,
                  tone: toneBadgeFor(rescan.tone),
                ),
              ],
            ),
            AppSpacing.v12,
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: _nextStyle,
                  icon: const Icon(
                    PhosphorIconsRegular.arrowsClockwise,
                    size: 20,
                  ),
                  label: const Text('Volver a generar'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () =>
                      setState(() => _showOriginal = !_showOriginal),
                  icon: Icon(
                    _showOriginal
                        ? PhosphorIconsRegular.sparkle
                        : PhosphorIconsRegular.clockCounterClockwise,
                    size: 20,
                  ),
                  label: Text(
                    _showOriginal ? 'Ver sugerencia' : 'Ver borrador original',
                  ),
                ),
              ],
            ),
            AppSpacing.v8,
            Row(
              children: [
                Text(
                  '¿Te sirvió?',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: _muted(isDark),
                  ),
                ),
                AppSpacing.h8,
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'Me sirvió',
                  icon: Icon(
                    _thumbUp == true
                        ? PhosphorIconsFill.thumbsUp
                        : PhosphorIconsRegular.thumbsUp,
                    size: 22,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _thumbUp = true);
                  },
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'No me sirvió',
                  icon: Icon(
                    _thumbUp == false
                        ? PhosphorIconsFill.thumbsDown
                        : PhosphorIconsRegular.thumbsDown,
                    size: 22,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _thumbUp = false);
                  },
                ),
              ],
            ),
            Text(
              'Tu retroalimentación es privada y las sugerencias son opcionales: tú decides qué enviar.',
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                color: _muted(isDark),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _findingCard(ThemeData theme, bool isDark, int index, BiffFinding f) {
    final selected = _included.contains(index);
    return _card(
      isDark,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: 'Prioridad ${f.priority.label}',
                tone: priorityBadgeFor(f.priority),
              ),
            ],
          ),
          AppSpacing.v8,
          Text(
            '"${f.phrase}"',
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
              height: 1.35,
            ),
          ),
          AppSpacing.v4,
          Text(
            'Por qué cambiarla: ${f.why}',
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              color: _muted(isDark),
              height: 1.4,
            ),
          ),
          AppSpacing.v8,
          Text(
            f.suggestionLabel,
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          if (f.autoFixable)
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: false,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Incluir este cambio'),
                value: selected,
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _included.add(index);
                  } else {
                    _included.remove(index);
                  }
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildApplyBar(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s12,
        AppSpacing.s24,
        AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ),
            AppSpacing.h12,
            Expanded(
              flex: 2,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(context, _suggestion);
                },
                child: const Text('Aplicar al borrador'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

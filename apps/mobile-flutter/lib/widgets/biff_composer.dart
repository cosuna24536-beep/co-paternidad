import 'dart:async';

import 'package:flutter/material.dart';
import '../models/form_hints.dart';
import 'disabled_reason.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/biff_analyzer.dart';
import '../theme/app_theme.dart';
import 'app_custom_icon.dart';
import 'biff_review_sheet.dart';
import 'micro_motion.dart';
import 'status_badge.dart';
import 'tone_needle.dart';

/// Compositor tipo pildora con selector de modo, etiqueta de tono + intensidad,
/// interruptor de revision y boton de envio de 48 px.
class BiffComposer extends StatefulWidget {
  final TextEditingController controller;
  final bool isSending;
  final Future<void> Function() onSend;
  final ValueChanged<bool>? onReviewChanged;

  const BiffComposer({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
    this.onReviewChanged,
  });

  @override
  State<BiffComposer> createState() => BiffComposerState();
}

class BiffComposerState extends State<BiffComposer> {
  BiffMode _mode = BiffMode.biff;
  bool _reviewOn = true;
  bool _toneOpen = false;
  BiffAnalysis? _analysis;
  bool _neutralized = false;
  Timer? _neutralTimer;

  BiffMode get mode => _mode;
  bool get reviewOn => _reviewOn;

  /// Analisis vigente del borrador (null si la revision esta apagada o vacio).
  BiffAnalysis? get analysis => _analysis;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
    _onText();
  }

  @override
  void dispose() {
    _neutralTimer?.cancel();
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  bool _isCalm(ToneLabel t) =>
      t == ToneLabel.neutral || t == ToneLabel.colaborativo;

  void _onText() {
    final text = widget.controller.text;
    final next = (_reviewOn && text.trim().isNotEmpty)
        ? analyzeMessage(text, mode: _mode)
        : null;
    if (!mounted) return;
    final prev = _analysis;
    final neutralized =
        prev != null &&
        next != null &&
        !_isCalm(prev.tone) &&
        _isCalm(next.tone);
    setState(() {
      _analysis = next;
      if (neutralized) _neutralized = true;
      if (next == null) _neutralized = false;
    });
    if (neutralized) {
      _neutralTimer?.cancel();
      _neutralTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) setState(() => _neutralized = false);
      });
    }
  }

  Future<void> _openReview() async {
    final result = await showBiffReviewSheet(
      context,
      initialText: widget.controller.text,
      mode: _mode,
    );
    if (result != null && result.isNotEmpty && mounted) {
      widget.controller.text = result;
      widget.controller.selection = TextSelection.collapsed(
        offset: result.length,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final a = _analysis;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s12,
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (a != null) ...[
                  StatusBadge(label: a.chipLabel, tone: toneBadgeFor(a.tone)),
                  AppSpacing.h8,
                  ToneNeedle(position: toneNeedlePosition(a.tone, a.intensity)),
                  if (_neutralized) ...[
                    AppSpacing.h8,
                    DrawnCheck(
                      key: const ValueKey('tone_neutralized_check'),
                      color: theme.colorScheme.primary,
                      size: 18,
                      strokeWidth: 2.2,
                    ),
                  ],
                ] else
                  Text(
                    _reviewOn ? 'Tono: ${_mode.label}' : 'Revisión apagada',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: muted,
                    ),
                  ),
                const Spacer(),
                IconButton(
                  key: const Key('biff-tone-toggle'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: _toneOpen ? 'Ocultar opciones de tono' : 'Tono',
                  icon: AppCustomIcon(
                    AppCustomIconId.tonoMensaje,
                    size: 20,
                    color: _toneOpen ? theme.colorScheme.primary : muted,
                  ),
                  onPressed: () => setState(() => _toneOpen = !_toneOpen),
                ),
              ],
            ),
            if (_toneOpen) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final m in BiffMode.values) ...[
                      ChoiceChip(
                        label: Text(m.label),
                        selected: m == _mode,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) {
                          setState(() => _mode = m);
                          _onText();
                        },
                      ),
                      AppSpacing.h8,
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Text(
                  _mode.description,
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    color: muted,
                    height: 1.3,
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    'Revisar tono',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: muted,
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    label: 'Activar revisión de tono',
                    child: Switch(
                      value: _reviewOn,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onChanged: (v) {
                        setState(() => _reviewOn = v);
                        widget.onReviewChanged?.call(v);
                        _onText();
                      },
                    ),
                  ),
                ],
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceElevatedDark
                          : AppTheme.backgroundLight,
                      borderRadius: AppRadius.br24,
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: widget.controller,
                            style: AppTypography.sans(
                              fontSize: AppTypography.body16,
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Escribe un mensaje...',
                              hintStyle: AppTypography.sans(
                                fontSize: AppTypography.body16,
                                color: muted,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s16,
                                vertical: AppSpacing.s12,
                              ),
                            ),
                            minLines: 1,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          icon: AppCustomIcon(
                            AppCustomIconId.tonoMensaje,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                          tooltip: 'Revisar mensaje',
                          onPressed: _openReview,
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.h8,
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton.filled(
                    tooltip: 'Enviar',
                    onPressed:
                        (widget.isSending ||
                            messageSendHint(widget.controller.text) != null)
                        ? null
                        : widget.onSend,
                    icon: widget.isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            PhosphorIconsRegular.paperPlaneRight,
                            size: 22,
                          ),
                  ),
                ),
              ],
            ),
            DisabledReason(reason: messageSendHint(widget.controller.text)),
          ],
        ),
      ),
    );
  }
}

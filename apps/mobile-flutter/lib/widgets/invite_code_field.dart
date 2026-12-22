import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/deep_link_service.dart';
import '../theme/app_palettes.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'micro_motion.dart';

/// Normaliza lo escrito/pegado: si trae un enlace o mensaje extrae el codigo,
/// deja solo A-Z/0-9 en mayusculas y recorta a [length].
String normalizeInviteCode(String raw, {int length = 8}) {
  var text = raw.trim();
  final looksPasted =
      text.contains(RegExp(r'[^A-Za-z0-9]')) || text.length > length;
  if (looksPasted) {
    text = DeepLinkService.extractInviteCode(text) ?? text;
  }
  text = text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return text.length > length ? text.substring(0, length) : text;
}

class InviteCodeFormatter extends TextInputFormatter {
  final int length;
  const InviteCodeFormatter({this.length = 8});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = normalizeInviteCode(newValue.text, length: length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Codigo de invitacion en casillas por caracter. Un TextField real (oculto)
/// recibe teclado, autocompletado y pegado; las casillas lo reflejan. Conserva
/// el [controller] original: el flujo y la validacion de quien lo usa no cambian.
class InviteCodeField extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final bool hasError;

  /// Sube cada vez que hay un error para sacudir las casillas.
  final int errorTrigger;

  /// Muestra palomita dibujada al unirse con exito.
  final bool success;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;

  const InviteCodeField({
    super.key,
    required this.controller,
    this.length = 8,
    this.hasError = false,
    this.errorTrigger = 0,
    this.success = false,
    this.onCompleted,
    this.onChanged,
  });

  @override
  State<InviteCodeField> createState() => _InviteCodeFieldState();
}

class _InviteCodeFieldState extends State<InviteCodeField> {
  final _focus = FocusNode();
  String _last = '';

  @override
  void initState() {
    super.initState();
    _last = widget.controller.text;
    widget.controller.addListener(_onText);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(InviteCodeField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  void _onText() {
    final text = widget.controller.text;
    if (text == _last) return;
    final grew = text.length > _last.length;
    _last = text;
    if (grew) HapticFeedback.selectionClick();
    widget.onChanged?.call(text);
    if (text.length == widget.length) {
      widget.onCompleted?.call(text);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final text = widget.controller.text;
    final reduced = AppMotion.reduced(context);
    final activeIndex = _focus.hasFocus
        ? text.length.clamp(0, widget.length - 1)
        : -1;

    final boxes = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < widget.length; i++)
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: _CodeBox(
                char: i < text.length ? text[i] : '',
                active: i == activeIndex,
                error: widget.hasError,
                success: widget.success,
                reduced: reduced,
                palette: palette,
              ),
            ),
          ),
      ],
    );

    return Semantics(
      textField: true,
      label: 'Código de invitación',
      value: text.isEmpty
          ? 'vacío'
          : '${text.length} de ${widget.length} caracteres',
      child: ExcludeSemantics(
        child: Shake(
          trigger: widget.errorTrigger,
          child: Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _focus.requestFocus(),
                child: boxes,
              ),
              // Campo real: ocupa el area de las casillas, invisible.
              Positioned.fill(
                child: Opacity(
                  opacity: 0.0,
                  child: TextField(
                    key: const ValueKey('invite_code_input'),
                    controller: widget.controller,
                    focusNode: _focus,
                    autocorrect: false,
                    enableSuggestions: false,
                    showCursor: false,
                    textCapitalization: TextCapitalization.characters,
                    keyboardType: TextInputType.visiblePassword,
                    inputFormatters: [
                      InviteCodeFormatter(length: widget.length),
                    ],
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  final String char;
  final bool active;
  final bool error;
  final bool success;
  final bool reduced;
  final PaletteColors palette;

  const _CodeBox({
    required this.char,
    required this.active,
    required this.error,
    required this.success,
    required this.reduced,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = error
        ? AppTheme.errorColor
        : success
        ? palette.secondary
        : active
        ? palette.primary
        : palette.outline;
    return AnimatedContainer(
      duration: reduced ? Duration.zero : AppMotion.micro,
      constraints: const BoxConstraints(minWidth: 28, maxWidth: 44),
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.br12,
        border: Border.all(color: borderColor, width: active || error ? 2 : 1),
      ),
      child: success
          ? DrawnCheck(color: palette.secondary, size: 18, strokeWidth: 2.2)
          : AnimatedSwitcher(
              duration: reduced ? Duration.zero : AppMotion.micro,
              transitionBuilder: (c, a) => ScaleTransition(
                scale: Tween<double>(begin: 0.6, end: 1).animate(a),
                child: FadeTransition(opacity: a, child: c),
              ),
              child: Text(
                char,
                key: ValueKey<String>(char),
                style: AppTypography.mono(
                  fontSize: AppTypography.title22,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// TextFormField que valida al SALIR del campo (perdida de foco), no solo al
/// enviar. Tras la primera salida revalida mientras se corrige
/// ([AutovalidateMode.onUserInteraction]) para que el error desaparezca en
/// cuanto se arregla. El texto de error lo define el [validator]: tranquilo y
/// con el siguiente paso ("Falta el titulo. Escribe como reconocerlo.").
class BlurValidatedField extends StatefulWidget {
  final TextEditingController controller;
  final InputDecoration decoration;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final FocusNode? focusNode;

  const BlurValidatedField({
    super.key,
    required this.controller,
    required this.validator,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.focusNode,
  });

  @override
  State<BlurValidatedField> createState() => _BlurValidatedFieldState();
}

class _BlurValidatedFieldState extends State<BlurValidatedField> {
  final _fieldKey = GlobalKey<FormFieldState<String>>();
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _blurred = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (_focus.hasFocus) return;
    // Salio del campo: valida una vez y activa revalidacion al corregir.
    if (!_blurred) setState(() => _blurred = true);
    _fieldKey.currentState?.validate();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: _fieldKey,
      controller: widget.controller,
      focusNode: _focus,
      decoration: widget.decoration,
      validator: widget.validator,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      maxLength: widget.maxLength,
      autovalidateMode: _blurred
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
    );
  }
}

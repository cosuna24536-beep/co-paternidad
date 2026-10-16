import 'package:flutter/material.dart';

/// Diálogo reutilizable y seguro para el ciclo de vida de Flutter.
/// Evita fugas y el error "Failed assertion: _dependents.isEmpty" gestionando
/// el [TextEditingController] dentro del State del widget y destruyéndolo
/// únicamente cuando la animación de salida finaliza.
Future<String?> showTextInputDialog({
  required BuildContext context,
  required String title,
  required String labelText,
  String? hintText,
  String? initialValue,
  String confirmLabel = 'Guardar',
  String cancelLabel = 'Cancelar',
  TextCapitalization textCapitalization = TextCapitalization.sentences,
  TextInputType keyboardType = TextInputType.text,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _TextInputDialog(
      title: title,
      labelText: labelText,
      hintText: hintText,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      textCapitalization: textCapitalization,
      keyboardType: keyboardType,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  final String title;
  final String labelText;
  final String? hintText;
  final String? initialValue;
  final String confirmLabel;
  final String cancelLabel;
  final TextCapitalization textCapitalization;
  final TextInputType keyboardType;

  const _TextInputDialog({
    required this.title,
    required this.labelText,
    this.hintText,
    this.initialValue,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.textCapitalization,
    required this.keyboardType,
  });

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      Navigator.of(context).pop(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: widget.textCapitalization,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

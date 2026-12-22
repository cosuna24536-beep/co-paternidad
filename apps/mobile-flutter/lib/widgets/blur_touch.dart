import 'package:flutter/material.dart';

/// Marca un campo como "tocado" cuando pierde el foco DESPUES de haberlo
/// tenido. Sirve para mostrar el error de un TextField solo al salir de el:
/// nunca al entrar a la pantalla ni mientras se escribe por primera vez.
/// [onTouched] se llama una vez, fuera del frame de construccion.
class BlurTouch {
  BlurTouch(this._onTouched) {
    focus.addListener(_listen);
  }

  final VoidCallback _onTouched;
  final FocusNode focus = FocusNode();
  bool touched = false;
  bool _hadFocus = false;

  void _listen() {
    if (focus.hasFocus) {
      _hadFocus = true;
      return;
    }
    if (!_hadFocus || touched) return;
    touched = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTouched());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Texto de error solo si ya se salio del campo y [message] no es nulo.
  String? errorFor(String? message) => touched ? message : null;

  void dispose() {
    focus.removeListener(_listen);
    focus.dispose();
  }
}

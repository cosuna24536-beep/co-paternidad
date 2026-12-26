// Motivos breves por los que un boton principal esta deshabilitado. Texto
// tranquilo con el siguiente paso. null = el boton se puede usar.
// Nunca revela si una cuenta existe (registro/login).

import 'number_input.dart';

double? _parseAmount(String raw) => parseMoneyInput(raw).value;

/// Paso del formulario de gasto (0 titulo, 1 monto, 2 hijo/a, 3 revision).
String? expenseStepHint({
  required int step,
  required String title,
  required String amount,
  required String? childId,
}) {
  switch (step) {
    case 0:
      return title.trim().isEmpty ? 'Escribe el título para continuar' : null;
    case 1:
      final n = _parseAmount(amount);
      return (n == null || n <= 0)
          ? 'Completa el monto para continuar'
          : null;
    case 2:
      return childId == null ? 'Elige un hijo/a para continuar' : null;
    default:
      return null;
  }
}

String? messageSendHint(String text) =>
    text.trim().isEmpty ? 'Escribe un mensaje para enviar' : null;

String? eventSaveHint({required String title}) =>
    title.trim().isEmpty ? 'Escribe el título para guardar el evento' : null;

/// Registro por pasos: paso 0 correo, paso 1 nombre y contrasena. Solo falta
/// de datos: nunca dice si la cuenta existe ni expone reglas del servidor.
String? registerStepHint({
  required int step,
  required String email,
  required String name,
  required String password,
}) {
  if (step == 0) {
    return email.trim().isEmpty ? 'Escribe tu correo para continuar' : null;
  }
  if (name.trim().isEmpty) return 'Escribe tu nombre para registrarte';
  if (password.isEmpty) return 'Crea una contraseña para registrarte';
  return null;
}

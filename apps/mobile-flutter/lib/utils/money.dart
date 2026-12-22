/// Formatea importes en MXN con separador de miles: 1275 -> $1,275.
String fmtMoney(num v, [int decimals = 2]) {
  final neg = v < 0;
  final fixed = v.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final dec = parts.length > 1 ? '.${parts[1]}' : '';
  return '${neg ? '-' : ''}\$$intPart$dec';
}

/// Formato MXN unico para saldo, listas, hoja de detalle y avisos: siempre 2
/// decimales (\$1,275.00). No cambia montos, solo la presentacion.
String fmtMxn(num v) => fmtMoney(v, 2);

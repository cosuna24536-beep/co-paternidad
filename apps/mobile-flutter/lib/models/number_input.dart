// Parser numerico/monetario tolerante (ley de Postel): acepta lo que la
// persona pega de WhatsApp o del banco y normaliza antes de validar.
// Rechaza lo ambiguo con un mensaje tranquilo, sin castigar.

class NumberParse {
  const NumberParse.ok(double this.value) : error = null;
  const NumberParse.fail(String this.error) : value = null;

  final double? value;
  final String? error;

  bool get ok => value != null;
}

const _kGroup = r'[  ]';
final _kToken = RegExp(r'(-)?\d+(?:[  .,]\d+)*');
final _kDigits = RegExp(r'^\d+$');

/// Monto en pesos: acepta `$1,250.50`, `1250,50`, `1 250`, `$350`,
/// `350 MXN`, `1.250,50`. Cero se devuelve tal cual: cada campo conserva
/// su propia regla de rango.
NumberParse parseMoneyInput(String? raw) =>
    _parse(raw, money: true, example: '350.50', what: 'el monto en pesos');

/// Medida decimal (estatura, peso): un solo separador es siempre decimal.
NumberParse parseMeasureInput(String? raw, {String example = '92.5'}) =>
    _parse(raw, money: false, example: example, what: 'solo el número');

NumberParse _parse(
  String? raw, {
  required bool money,
  required String example,
  required String what,
}) {
  final text = (raw ?? '').replaceAll('−', '-').trim();
  final noNumber = 'Escribe $what, por ejemplo $example.';
  if (text.isEmpty) return NumberParse.fail(noNumber);

  final matches = _kToken.allMatches(text).toList();
  if (matches.isEmpty) return NumberParse.fail(noNumber);
  if (matches.length > 1) {
    return NumberParse.fail(
      'Veo más de un número. Escribe solo uno, por ejemplo $example.',
    );
  }
  final m = matches.single;
  if (m.group(1) != null) {
    return NumberParse.fail(
      'Aquí no se puede un valor negativo. Escribe solo la cantidad, por ejemplo $example.',
    );
  }
  // ".50" suelto: ambiguo, mejor pedirlo completo.
  if (m.start > 0 && '.,'.contains(text[m.start - 1])) {
    return NumberParse.fail('Escríbelo completo, por ejemplo 0$example.');
  }

  final v = _normalize(m.group(0)!, money: money);
  if (v == null) {
    return NumberParse.fail(
      money
          ? 'No pude leer ese formato. Usa, por ejemplo, 1250.50 o 1,250.50.'
          : 'No pude leer ese formato. Usa, por ejemplo, $example.',
    );
  }
  return NumberParse.ok(v);
}

bool _groupsOk(List<String> g) {
  if (g.isEmpty) return false;
  if (!_kDigits.hasMatch(g.first) || g.first.length > 3) return false;
  for (final p in g.skip(1)) {
    if (p.length != 3 || !_kDigits.hasMatch(p)) return false;
  }
  return true;
}

double? _normalize(String tok, {required bool money}) {
  if (RegExp(_kGroup).hasMatch(tok)) {
    if (!money) return null;
    final parts = tok.split(RegExp(_kGroup));
    final last = RegExp(r'^(\d{3})(?:[.,](\d{1,2}))?$').firstMatch(parts.last);
    if (last == null) return null;
    final head = parts.sublist(0, parts.length - 1);
    if (!_groupsOk(head)) return null;
    if (head.skip(1).any((p) => p.length != 3)) return null;
    final whole = head.join() + last.group(1)!;
    return double.parse(
      last.group(2) == null ? whole : '$whole.${last.group(2)}',
    );
  }

  final dots = '.'.allMatches(tok).length;
  final commas = ','.allMatches(tok).length;
  if (dots + commas == 0) return double.parse(tok);

  if (!money) {
    if (dots + commas != 1) return null;
    return double.parse(tok.replaceAll(',', '.'));
  }

  if (dots > 0 && commas > 0) {
    final decSep = tok.lastIndexOf('.') > tok.lastIndexOf(',') ? '.' : ',';
    final thouSep = decSep == '.' ? ',' : '.';
    if (decSep.allMatches(tok).length != 1) return null;
    final i = tok.indexOf(decSep);
    final frac = tok.substring(i + 1);
    if (frac.isEmpty || frac.length > 2 || !_kDigits.hasMatch(frac)) {
      return null;
    }
    final groups = tok.substring(0, i).split(thouSep);
    if (!_groupsOk(groups)) return null;
    return double.parse('${groups.join()}.$frac');
  }

  final sep = dots > 0 ? '.' : ',';
  final parts = tok.split(sep);
  if (parts.length > 2) {
    return _groupsOk(parts) ? double.parse(parts.join()) : null;
  }
  final head = parts[0];
  final after = parts[1];
  if (after.length <= 2) return double.parse('$head.$after');
  // 3 digitos tras una coma = miles al estilo mexicano; con punto es ambiguo.
  if (after.length == 3 && sep == ',' && head.length <= 3) {
    return double.parse('$head$after');
  }
  return null;
}

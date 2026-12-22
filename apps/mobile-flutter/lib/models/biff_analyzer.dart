/// Motor local de analisis de tono y reescritura BIFF en espanol.
///
/// Determinista y sin red: cada hallazgo cita la frase exacta del borrador.
/// La reescritura solo quita o sustituye frases senaladas y agrega, como
/// maximo, una frase de cortesia o de enfoque en los ninos; nunca reinterpreta
/// el contenido del mensaje (fechas, horas, montos y peticiones se conservan).
library;

enum BiffPriority { alta, media, baja }

extension BiffPriorityLabel on BiffPriority {
  String get label => switch (this) {
    BiffPriority.alta => 'Alta',
    BiffPriority.media => 'Media',
    BiffPriority.baja => 'Baja',
  };
}

enum BiffMode { biff, directo, cordial, firme }

extension BiffModeInfo on BiffMode {
  String get label => switch (this) {
    BiffMode.biff => 'BIFF',
    BiffMode.directo => 'Directo',
    BiffMode.cordial => 'Cordial',
    BiffMode.firme => 'Firme',
  };

  String get description => switch (this) {
    BiffMode.biff =>
      'Breve, Informativo, Firme y Amigable: solo hechos y una petición clara.',
    BiffMode.directo =>
      'Va al punto en pocas palabras, sin rodeos ni reproches.',
    BiffMode.cordial =>
      'Tono amable y cooperativo, con saludo y agradecimiento.',
    BiffMode.firme => 'Marca tu límite con claridad y respeto, sin atacar.',
  };

  /// Largo recomendado antes de avisar que el mensaje es extenso.
  int get maxChars => switch (this) {
    BiffMode.biff => 300,
    BiffMode.directo => 200,
    BiffMode.cordial => 400,
    BiffMode.firme => 250,
  };

  BiffStyle get defaultStyle => switch (this) {
    BiffMode.cordial => BiffStyle.cortesCooperativo,
    _ => BiffStyle.firmeBreve,
  };
}

enum BiffStyle { firmeBreve, cortesCooperativo, centradoNinos }

extension BiffStyleInfo on BiffStyle {
  String get label => switch (this) {
    BiffStyle.firmeBreve => 'Firme y breve',
    BiffStyle.cortesCooperativo => 'Cortés y cooperativo',
    BiffStyle.centradoNinos => 'Centrado en los niños',
  };

  /// Nombre equivalente en el desplegable "Modificar tono".
  String get toneLabel => switch (this) {
    BiffStyle.firmeBreve => 'Neutral',
    BiffStyle.cortesCooperativo => 'Colaborativo',
    BiffStyle.centradoNinos => 'Centrado en el niño',
  };
}

enum ToneLabel { confrontativo, tenso, neutral, colaborativo }

extension ToneLabelInfo on ToneLabel {
  String get label => switch (this) {
    ToneLabel.confrontativo => 'Confrontativo',
    ToneLabel.tenso => 'Tenso',
    ToneLabel.neutral => 'Neutral',
    ToneLabel.colaborativo => 'Colaborativo',
  };
}

enum ToneIntensity { bajo, medio, alto }

extension ToneIntensityLabel on ToneIntensity {
  String get label => switch (this) {
    ToneIntensity.bajo => 'Bajo',
    ToneIntensity.medio => 'Medio',
    ToneIntensity.alto => 'Alto',
  };
}

class BiffFinding {
  final int start;
  final int end;

  /// Frase exacta del borrador original.
  final String phrase;
  final BiffPriority priority;
  final String why;

  /// Texto sustituto. `''` = quitar la frase; `null` = solo aviso, no se
  /// modifica automaticamente.
  final String? replacement;

  const BiffFinding({
    required this.start,
    required this.end,
    required this.phrase,
    required this.priority,
    required this.why,
    required this.replacement,
  });

  bool get autoFixable => replacement != null;

  String get suggestionLabel {
    final r = replacement;
    if (r == null) return 'Revísala tú: reformúlala con tus palabras.';
    if (r.isEmpty) return 'Quitar esta frase';
    return 'Cambiar por: "$r"';
  }
}

class BiffAnalysis {
  final String text;
  final List<BiffFinding> findings;
  final ToneLabel tone;
  final ToneIntensity intensity;
  final String? lengthNote;

  const BiffAnalysis({
    required this.text,
    required this.findings,
    required this.tone,
    required this.intensity,
    this.lengthNote,
  });

  bool get isHostile => tone == ToneLabel.confrontativo;
  bool get isEmpty => text.trim().isEmpty;
  String get chipLabel => '${tone.label} • ${intensity.label}';
}

class _Rule {
  final RegExp pattern;
  final BiffPriority priority;
  final String why;
  final String? Function(String match)? replace;
  const _Rule(this.pattern, this.priority, this.why, this.replace);
}

RegExp _w(String p, {bool ci = true}) => RegExp(
  '(?<![\\p{L}])(?:$p)(?![\\p{L}])',
  caseSensitive: !ci,
  unicode: true,
);

String? _remove(String _) => '';
String? _advisory(String _) => null;

final List<_Rule> _rules = [
  _Rule(
    _w(
      r'eres\s+(?:(?:un|una|muy|tan|completamente|realmente)\s+)*'
      r'(?:irresponsable|inútil|idiota|imbécil|estúpid[oa]|ridícul[oa]|desastre|'
      r'mentiros[oa]|egoísta|inmadur[oa]|loc[oa]|basura|patétic[oa]|incompetente|'
      r'mal[oa]?\s+(?:padre|madre)|pésim[oa]\s+(?:padre|madre))',
    ),
    BiffPriority.alta,
    'Es un ataque personal: no aporta información y provoca que la otra persona se defienda.',
    _remove,
  ),
  _Rule(
    _w(
      r'no\s+sirves|me\s+tienes\s+harto|me\s+tienes\s+harta|estoy\s+harto\s+de\s+ti|'
      r'estoy\s+harta\s+de\s+ti|me\s+das\s+asco|ya\s+me\s+cansé\s+de\s+ti',
    ),
    BiffPriority.alta,
    'Expresa desprecio hacia la persona, no sobre el tema que necesitas resolver.',
    _remove,
  ),
  _Rule(
    _w(
      r'pendej[oa]s?|idiotas?|imbéciles?|estúpid[oa]s?|maldit[oa]s?|mierda|carajo|'
      r'put[oa]s?|chingad[oa]s?|cabr[oó]n(?:a)?|pinche|culer[oa]',
    ),
    BiffPriority.alta,
    'Lenguaje ofensivo: puede quedar como evidencia en tu contra y escala el conflicto.',
    _remove,
  ),
  _Rule(
    _w(r'te\s+voy\s+a\s+demandar|voy\s+a\s+demandarte'),
    BiffPriority.alta,
    'Una amenaza directa cierra el diálogo. Puedes mencionar la vía legal como último recurso, sin amenazar.',
    (_) => 'buscaré orientación legal si no llegamos a un acuerdo',
  ),
  _Rule(
    _w(
      r'te\s+voy\s+a\s+quitar\s+(?:a\s+)?(?:los\s+niños|al\s+niño|a\s+la\s+niña|a\s+mis\s+hijos|la\s+custodia)|'
      r'te\s+vas\s+a\s+arrepentir|ya\s+verás|me\s+las\s+vas\s+a\s+pagar|'
      r'no\s+vas\s+a\s+volver\s+a\s+ver\s+a\s+(?:los\s+niños|tus\s+hijos|tu\s+hijo|tu\s+hija)',
    ),
    BiffPriority.alta,
    'Es una amenaza y puede afectar tu postura ante un juez. Pide lo que necesitas sin intimidar.',
    _remove,
  ),
  _Rule(
    _w(
      r'(?:es|fue|por)\s+tu\s+culpa|tú\s+tienes\s+la\s+culpa|tu\s+culpa|'
      r'tú\s+(?:siempre\s+)?(?:lo\s+)?arruinas',
    ),
    BiffPriority.alta,
    'Culpar genera defensa. Describe el hecho y lo que necesitas que cambie.',
    _advisory,
  ),
  _Rule(
    _w(r'me\s+mentiste|me\s+estás\s+mintiendo|mientes|mentiras?'),
    BiffPriority.alta,
    'Acusar de mentir sin prueba escala el conflicto. Di qué no coincide con lo acordado.',
    _advisory,
  ),
  _Rule(
    _w(
      r'(?:los\s+niños|el\s+niño|la\s+niña|mis\s+hijos|tu\s+hijo|tu\s+hija|tus\s+hijos)\s+'
      r'(?:te\s+odian|ya\s+no\s+te\s+quieren|sufren\s+por\s+tu\s+culpa|no\s+quieren\s+verte)|'
      r'dile\s+a\s+(?:tu\s+hijo|tu\s+hija|los\s+niños)\s+que',
    ),
    BiffPriority.alta,
    'Usar a los niños como argumento o mensajeros les hace daño. Habla de tus necesidades, no de lo que sienten ellos.',
    _advisory,
  ),
  _Rule(
    _w(
      r'como\s+siempre|qué\s+novedad|qué\s+sorpresa|obviamente|obvio|ni\s+modo|'
      r'por\s+supuesto\s+que\s+no',
    ),
    BiffPriority.media,
    'Suena sarcástico. El sarcasmo se lee como burla y no ayuda a resolver.',
    _remove,
  ),
  _Rule(
    _w(
      r'tienes\s+que|debes|exijo|te\s+exijo|te\s+ordeno|haz\s+lo\s+que\s+te\s+digo',
    ),
    BiffPriority.media,
    'Suena a orden. Pídelo como petición: "Te pido que…" o "¿Podrías…?".',
    _advisory,
  ),
  _Rule(
    RegExp(r'(?<![\p{L}])[A-ZÁÉÍÓÚÑ]{4,}(?![\p{L}])', unicode: true),
    BiffPriority.media,
    'Las mayúsculas se leen como gritos.',
    (m) => m.toLowerCase(),
  ),
  _Rule(
    _w(r'siempre|nunca|jamás|todo\s+el\s+tiempo|cada\s+vez'),
    BiffPriority.baja,
    'Los absolutos ("siempre", "nunca") invitan a discutir ejemplos. Mejor cita el hecho concreto y su fecha.',
    _advisory,
  ),
  _Rule(
    RegExp(r'¡{2,}|!{2,}|\?{2,}|¿{2,}', unicode: true),
    BiffPriority.baja,
    'Signos repetidos aumentan la intensidad sin añadir información.',
    (m) => m[0],
  ),
];

final RegExp _cooperative = _w(
  r'gracias|por\s+favor|te\s+propongo|podrías|podrias|te\s+parece|agradezco|'
  r'acordemos|juntos|qué\s+opinas|con\s+gusto|si\s+te\s+parece',
);

int _weight(BiffPriority p) => switch (p) {
  BiffPriority.alta => 3,
  BiffPriority.media => 2,
  BiffPriority.baja => 1,
};

BiffAnalysis analyzeMessage(String text, {BiffMode mode = BiffMode.biff}) {
  final taken = <(int, int)>[];
  final found = <BiffFinding>[];
  for (final rule in _rules) {
    for (final m in rule.pattern.allMatches(text)) {
      final overlaps = taken.any((r) => m.start < r.$2 && m.end > r.$1);
      if (overlaps) continue;
      taken.add((m.start, m.end));
      found.add(
        BiffFinding(
          start: m.start,
          end: m.end,
          phrase: text.substring(m.start, m.end),
          priority: rule.priority,
          why: rule.why,
          replacement: rule.replace == null ? null : rule.replace!(m[0]!),
        ),
      );
    }
  }
  found.sort((a, b) => a.start.compareTo(b.start));

  final score = found.fold<int>(0, (s, f) => s + _weight(f.priority));
  final hasAlta = found.any((f) => f.priority == BiffPriority.alta);

  ToneLabel tone;
  if (hasAlta || score >= 5) {
    tone = ToneLabel.confrontativo;
  } else if (score >= 2) {
    tone = ToneLabel.tenso;
  } else if (_cooperative.hasMatch(text) && score == 0) {
    tone = ToneLabel.colaborativo;
  } else {
    tone = ToneLabel.neutral;
  }
  final intensity = score >= 6
      ? ToneIntensity.alto
      : score >= 3
      ? ToneIntensity.medio
      : ToneIntensity.bajo;

  String? lengthNote;
  if (text.trim().length > mode.maxChars) {
    lengthNote =
        'Es largo para el modo ${mode.label} (más de ${mode.maxChars} caracteres). Deja solo hechos y la petición.';
  }

  return BiffAnalysis(
    text: text,
    findings: found,
    tone: tone,
    intensity: intensity,
    lengthNote: lengthNote,
  );
}

/// Reglas locales y deterministas para suavizar frases que el analizador solo
/// avisa (sin reemplazo automatico). Se usan unicamente en el demo; fuera de
/// el la sugerencia real no cambia.
final List<(RegExp, String)> _softRules = [
  (_w(r'te\s+exijo|exijo'), 'te pido'),
  (_w(r'te\s+ordeno'), 'te pido'),
  (_w(r'haz\s+lo\s+que\s+te\s+digo'), 'te pido que lo hagamos como acordamos'),
  (_w(r'tienes\s+que|debes'), 'podrías'),
  (_w(r'por\s+tu\s+culpa'), 'a raíz de lo ocurrido'),
  (
    _w(r'(?:es|fue)\s+tu\s+culpa|tú\s+tienes\s+la\s+culpa|tu\s+culpa'),
    'esto fue difícil para ambos',
  ),
  (_w(r'tú\s+(?:siempre\s+)?(?:lo\s+)?arruinas'), 'esto se complicó'),
  (
    _w(r'me\s+mentiste|me\s+estás\s+mintiendo|mientes'),
    'lo que mencionas no coincide con lo acordado',
  ),
  (_w(r'mentiras?'), 'diferencias con lo acordado'),
  (
    _w(
      r'(?:los\s+niños|el\s+niño|la\s+niña|mis\s+hijos|tu\s+hijo|tu\s+hija|tus\s+hijos)\s+'
      r'(?:te\s+odian|ya\s+no\s+te\s+quieren|sufren\s+por\s+tu\s+culpa|no\s+quieren\s+verte)',
    ),
    'me preocupa cómo se sienten los niños',
  ),
  (
    _w(r'dile\s+a\s+(?:tu\s+hijo|tu\s+hija|los\s+niños)\s+que'),
    'conversemos con los niños para que',
  ),
  (_w(r'todo\s+el\s+tiempo|cada\s+vez'), 'con frecuencia'),
  (_w(r'siempre'), 'a veces'),
  (_w(r'nunca|jamás'), 'rara vez'),
];

/// Reemplazo suave para una frase solo-aviso, o null si no hay regla.
String? softReplacementFor(String phrase) {
  for (final (pattern, replacement) in _softRules) {
    if (pattern.hasMatch(phrase)) {
      return phrase.replaceAll(pattern, replacement);
    }
  }
  return null;
}

/// Copia los hallazgos solo-aviso con un reemplazo suave (demo).
List<BiffFinding> withSoftReplacements(Iterable<BiffFinding> findings) => [
  for (final f in findings)
    if (f.replacement != null)
      f
    else
      BiffFinding(
        start: f.start,
        end: f.end,
        phrase: f.phrase,
        priority: f.priority,
        why: f.why,
        replacement: softReplacementFor(f.phrase),
      ),
];

/// Aplica solo los hallazgos con reemplazo y luego ordena la puntuacion.
String applyFindings(String text, Iterable<BiffFinding> selected) {
  final list = selected.where((f) => f.autoFixable).toList()
    ..sort((a, b) => b.start.compareTo(a.start));
  var out = text;
  for (final f in list) {
    out = out.replaceRange(f.start, f.end, f.replacement!);
  }
  final tidy = tidyText(out);
  return tidy.isEmpty ? text : tidy;
}

String tidyText(String input) {
  var s = input;
  s = s.replaceAll(RegExp(r'[ \t]+'), ' ');
  s = s.replaceAllMapped(RegExp(r'\s+([,.;:!?])'), (m) => m[1]!);
  s = s.replaceAll(RegExp(r'([,;])(?:\s*[,;])+'), r'$1');
  s = s.replaceAllMapped(RegExp(r',\s*([.!?])'), (m) => m[1]!);
  s = s.replaceAll(RegExp(r'^[\s,;:.\-–]+'), '');
  s = s.replaceAll(RegExp(r'([.!?])\s*[,;]\s*'), r'$1 ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  s = s.replaceAllMapped(
    RegExp(r'^(\p{Ll})', unicode: true),
    (m) => m[1]!.toUpperCase(),
  );
  s = s.replaceAllMapped(
    RegExp(r'([.!?]\s+[¡¿]?)(\p{Ll})', unicode: true),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );
  return s;
}

final RegExp _filler = _w(
  r'la\s+verdad|o\s+sea|en\s+serio|de\s+verdad|realmente|literalmente|'
  r'la\s+neta|pues\s+nada',
);
final RegExp _greeting = RegExp(
  r'^\s*(?:hola|buen[oa]s|buen\s+d[ií]a)',
  caseSensitive: false,
  unicode: true,
);
final RegExp _thanks = RegExp(r'gracias|agradezco', caseSensitive: false);

/// Version reescrita del texto segun el estilo. Parte siempre del borrador
/// ya depurado con [applyFindings].
String rewriteInStyle(String cleaned, BiffStyle style) {
  var s = cleaned.trim();
  if (s.isEmpty) return s;
  switch (style) {
    case BiffStyle.firmeBreve:
      s = s.replaceAll(_filler, '');
      s = s.replaceAll('¡', '').replaceAll('!', '.');
      s = tidyText(s);
      if (!RegExp(r'[.?]$').hasMatch(s)) s = '$s.';
    case BiffStyle.cortesCooperativo:
      s = tidyText(s.replaceAll('¡', '').replaceAll('!', '.'));
      if (!_greeting.hasMatch(s)) s = 'Hola. $s';
      if (!RegExp(r'[.!?]$').hasMatch(s)) s = '$s.';
      if (!_thanks.hasMatch(s)) s = '$s Gracias por tu atención.';
    case BiffStyle.centradoNinos:
      s = tidyText(s.replaceAll('¡', '').replaceAll('!', '.'));
      if (!RegExp(r'[.!?]$').hasMatch(s)) s = '$s.';
      s = '$s Busquemos lo que sea mejor para los niños.';
  }
  return s;
}

/// Sugerencia completa: depura hallazgos + aplica estilo.
String buildSuggestion(BiffAnalysis a, BiffStyle style) =>
    rewriteInStyle(applyFindings(a.text, a.findings), style);

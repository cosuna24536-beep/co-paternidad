import 'expediente.dart';

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// "Diciembre 2026".
String monthHeading(DateTime d) {
  final m = _months[d.month - 1];
  return '${m[0].toUpperCase()}${m.substring(1)} ${d.year}';
}

/// Edad en la fecha del recuerdo ("2 años 3 meses", "8 meses", "3 semanas").
/// null si falta la fecha de nacimiento o es posterior al recuerdo.
String? ageAtLabel(DateTime? birth, DateTime at) {
  if (birth == null) return null;
  final b = DateTime(birth.year, birth.month, birth.day);
  final a = DateTime(at.year, at.month, at.day);
  if (a.isBefore(b)) return null;
  var months = (a.year - b.year) * 12 + (a.month - b.month);
  if (a.day < b.day) months--;
  if (months < 1) {
    final weeks = a.difference(b).inDays ~/ 7;
    if (weeks < 1) return 'Recién nacido/a';
    return '$weeks ${weeks == 1 ? 'semana' : 'semanas'}';
  }
  if (months < 12) return '$months ${months == 1 ? 'mes' : 'meses'}';
  final y = months ~/ 12;
  final rest = months % 12;
  final ys = '$y ${y == 1 ? 'año' : 'años'}';
  return rest == 0 ? ys : '$ys $rest ${rest == 1 ? 'mes' : 'meses'}';
}

DateTime? diaryPostDate(Map<dynamic, dynamic> post) {
  final raw = post['createdAt'] ?? post['created_at'];
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}

/// Hijo/a al que se refiere el recuerdo: por la etiqueta `[Categoria|Nombre]`
/// o, si no hay etiqueta, el unico hijo de la familia. null si es ambiguo
/// (varios hijos y sin etiqueta): no se adivina.
Map<String, dynamic>? diaryChildOf(
  Map<dynamic, dynamic> post,
  List<Map<String, dynamic>> children,
) {
  String nameOf(Map<String, dynamic> c) =>
      (c['displayName'] ?? c['name'] ?? '').toString().trim().toLowerCase();
  final tag = parseDiaryTag((post['content'] ?? '').toString());
  if (tag?.child != null) {
    final want = tag!.child!.trim().toLowerCase();
    for (final c in children) {
      if (nameOf(c) == want) return c;
    }
  }
  return children.length == 1 ? children.first : null;
}

/// Edad del hijo/a en la fecha del recuerdo, o null si no se puede afirmar.
String? diaryAgeLabel(
  Map<dynamic, dynamic> post,
  List<Map<String, dynamic>> children,
) {
  final at = diaryPostDate(post);
  final child = diaryChildOf(post, children);
  if (at == null || child == null) return null;
  final birth = DateTime.tryParse(
    '${child['birthDate'] ?? child['birth_date'] ?? ''}',
  );
  final label = ageAtLabel(birth, at);
  if (label == null) return null;
  final name = (child['displayName'] ?? child['name'] ?? '').toString().trim();
  return children.length > 1 && name.isNotEmpty ? '$name · $label' : label;
}

/// Entrada de la lista: encabezado de mes o recuerdo.
class DiaryRow {
  final String? heading;
  final Map<dynamic, dynamic>? post;
  const DiaryRow.heading(String this.heading) : post = null;
  const DiaryRow.post(Map<dynamic, dynamic> this.post) : heading = null;
}

/// Agrupa por mes (orden recibido) intercalando encabezados.
List<DiaryRow> diaryRowsByMonth(List<dynamic> posts) {
  final rows = <DiaryRow>[];
  String? last;
  for (final p in posts.whereType<Map>()) {
    final d = diaryPostDate(p);
    final h = d == null ? 'Reciente' : monthHeading(d);
    if (h != last) {
      rows.add(DiaryRow.heading(h));
      last = h;
    }
    rows.add(DiaryRow.post(p));
  }
  return rows;
}

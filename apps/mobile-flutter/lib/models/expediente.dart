// Logica pura del Expediente (Fase 7). Sin red ni UI: se reutiliza el API
// existente codificando el tipo en el titulo (registros medicos) o en una
// etiqueta [Categoria|Hijo] (diario). No hay promesas medicas: solo registro.

const symptomOptions = [
  'Fiebre',
  'Tos',
  'Congestión',
  'Dolor de cabeza',
  'Dolor de estómago',
  'Vómito',
  'Diarrea',
  'Sarpullido',
  'Dolor de oído',
  'Sin apetito',
  'Mal dormir',
  'Cansancio',
];

const symptomPrefix = 'Síntoma: ';
const medicationPrefix = 'Medicamento: ';

enum HealthKind {
  symptom,
  medication,
  appointment,
  prescription,
  diagnosis,
  other,
}

String buildSymptomTitle(List<String> chips) => '$symptomPrefix${chips.join(', ')}';

String buildMedicationTitle(String name) => '$medicationPrefix${name.trim()}';

HealthKind healthKindOf(Map<String, dynamic> record) {
  final type = record['record_type'] as String? ?? 'otro';
  final title = record['title'] as String? ?? '';
  switch (type) {
    case 'cita':
      return HealthKind.appointment;
    case 'diagnostico':
      return HealthKind.diagnosis;
    case 'receta':
      return title.startsWith(medicationPrefix)
          ? HealthKind.medication
          : HealthKind.prescription;
    default:
      return title.startsWith(symptomPrefix)
          ? HealthKind.symptom
          : HealthKind.other;
  }
}

String healthKindLabel(HealthKind k) => switch (k) {
  HealthKind.symptom => 'Síntoma',
  HealthKind.medication => 'Medicamento',
  HealthKind.appointment => 'Cita',
  HealthKind.prescription => 'Receta',
  HealthKind.diagnosis => 'Diagnóstico',
  HealthKind.other => 'Registro',
};

/// Titulo sin el prefijo de sintoma/medicamento (para mostrar).
String cleanHealthTitle(String title) {
  if (title.startsWith(symptomPrefix)) return title.substring(symptomPrefix.length);
  if (title.startsWith(medicationPrefix)) {
    return title.substring(medicationPrefix.length);
  }
  return title;
}

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Proxima cita (record_date >= hoy), la mas cercana. null si no hay.
Map<String, dynamic>? nextAppointment(List<dynamic> records, DateTime now) {
  final today = isoDate(now);
  Map<String, dynamic>? best;
  for (final r in records) {
    final m = r as Map<String, dynamic>;
    if (healthKindOf(m) != HealthKind.appointment) continue;
    final d = _day(m['record_date']);
    if (d == null || d.compareTo(today) < 0) continue;
    if (best == null || d.compareTo(_day(best['record_date'])!) < 0) best = m;
  }
  return best;
}

String? _day(dynamic raw) {
  if (raw is! String || raw.length < 10) return null;
  return raw.substring(0, 10);
}

class HealthDay {
  final String date; // yyyy-mm-dd
  final List<Map<String, dynamic>> items;
  const HealthDay(this.date, this.items);
}

/// Historial agrupado por fecha, mas reciente primero.
List<HealthDay> groupByDate(List<dynamic> records) {
  final map = <String, List<Map<String, dynamic>>>{};
  for (final r in records) {
    final m = r as Map<String, dynamic>;
    final d = _day(m['record_date']);
    if (d == null) continue;
    map.putIfAbsent(d, () => []).add(m);
  }
  final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final d in days) HealthDay(d, map[d]!)];
}

String dayLabel(String iso, DateTime now) {
  final today = isoDate(now);
  final yesterday = isoDate(now.subtract(const Duration(days: 1)));
  final tomorrow = isoDate(now.add(const Duration(days: 1)));
  if (iso == today) return 'Hoy';
  if (iso == yesterday) return 'Ayer';
  if (iso == tomorrow) return 'Mañana';
  final p = iso.split('-');
  return '${p[2]}/${p[1]}/${p[0]}';
}

// ── Registro diario por categorias (diario) ──────────────────────────────

class DailyCategory {
  final String key;
  final String label;
  final bool timed;
  const DailyCategory(this.key, this.label, {this.timed = false});
}

const dailyCategories = [
  DailyCategory('Comida', 'Comida', timed: true),
  DailyCategory('Sueño', 'Sueño', timed: true),
  DailyCategory('Escuela', 'Escuela', timed: true),
  DailyCategory('Juego', 'Juego', timed: true),
  DailyCategory('Ánimo', 'Ánimo'),
];

const milestoneTag = 'Hito';

const milestoneOptions = [
  'Primeros pasos',
  'Primeras palabras',
  'Primer día de escuela',
  'Se le cayó un diente',
  'Aprendió a leer',
  'Aprendió a andar en bici',
  'Aprendió a nadar',
  'Durmió toda la noche',
];

const moodOptions = ['Contento/a', 'Tranquilo/a', 'Cansado/a', 'Molesto/a'];

String buildDiaryContent(String tag, String text, {String? childName}) {
  final c = (childName == null || childName.isEmpty) ? '' : '|$childName';
  return '[$tag$c] ${text.trim()}'.trimRight();
}

class DiaryTag {
  final String tag;
  final String? child;
  final String text;
  const DiaryTag(this.tag, this.child, this.text);
}

final _tagRe = RegExp(r'^\[([^\]|]+)(?:\|([^\]]+))?\]\s*(.*)$', dotAll: true);

/// null si el recuerdo es texto libre (sin etiqueta del registro).
DiaryTag? parseDiaryTag(String content) {
  final m = _tagRe.firstMatch(content.trim());
  if (m == null) return null;
  final tag = m.group(1)!;
  final known = tag == milestoneTag || dailyCategories.any((c) => c.key == tag);
  if (!known) return null;
  return DiaryTag(tag, m.group(2), m.group(3) ?? '');
}

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '${d.inMinutes.toString().padLeft(2, '0')}:$s';
}

String durationText(Duration d) {
  if (d.inMinutes < 1) return '${d.inSeconds} s';
  if (d.inHours < 1) return '${d.inMinutes} min';
  final m = d.inMinutes.remainder(60);
  return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m min';
}

class DailySummary {
  final Set<String> done; // categorias registradas hoy
  final int total;
  final int milestonesToday;
  const DailySummary(this.done, this.total, this.milestonesToday);
  double get progress => total == 0 ? 0 : done.length / total;
}

/// Resumen de hoy: categorias distintas registradas (opcional por hijo/a).
DailySummary dailySummary(
  List<dynamic> posts,
  DateTime now, {
  String? childName,
}) {
  final today = isoDate(now);
  final done = <String>{};
  var hitos = 0;
  for (final p in posts) {
    final m = p as Map<String, dynamic>;
    final created = m['createdAt'] ?? m['created_at'];
    if (created is! String) continue;
    final local = DateTime.tryParse(created)?.toLocal();
    if (local == null || isoDate(local) != today) continue;
    final t = parseDiaryTag(m['content'] as String? ?? '');
    if (t == null) continue;
    if (childName != null && t.child != null && t.child != childName) continue;
    if (t.tag == milestoneTag) {
      hitos++;
    } else {
      done.add(t.tag);
    }
  }
  return DailySummary(done, dailyCategories.length, hitos);
}

class GrowthEvent {
  final String date; // yyyy-mm-dd
  final String title;
  final String? detail;
  final bool milestone;
  const GrowthEvent(this.date, this.title, this.detail, this.milestone);
}

/// Linea de tiempo de crecimiento de un hijo/a: medidas + hitos del diario.
List<GrowthEvent> growthTimeline({
  required List<dynamic> growth,
  required List<dynamic> posts,
  required String childName,
}) {
  final out = <GrowthEvent>[];
  for (final g in growth) {
    final m = g as Map<String, dynamic>;
    final d = _day(m['measurement_date']);
    if (d == null) continue;
    final parts = <String>[
      if (m['height_cm'] != null) '${_num(m['height_cm'])} cm',
      if (m['weight_kg'] != null) '${_num(m['weight_kg'])} kg',
    ];
    out.add(GrowthEvent(d, 'Medidas', parts.isEmpty ? null : parts.join(' · '), false));
  }
  for (final p in posts) {
    final m = p as Map<String, dynamic>;
    final t = parseDiaryTag(m['content'] as String? ?? '');
    if (t == null || t.tag != milestoneTag) continue;
    if (t.child != null && t.child != childName) continue;
    final created = m['createdAt'] ?? m['created_at'];
    final local = created is String ? DateTime.tryParse(created)?.toLocal() : null;
    if (local == null) continue;
    out.add(GrowthEvent(isoDate(local), t.text, null, true));
  }
  out.sort((a, b) => b.date.compareTo(a.date));
  return out;
}

String _num(dynamic v) {
  final n = (v as num).toDouble();
  return n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsFixed(1);
}

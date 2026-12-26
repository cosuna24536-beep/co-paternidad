/// Logica pura del calendario de custodia (Fase 2): plantillas de patron,
/// duenio de cada dia (con festivos e intercambios aceptados), pernoctas del
/// mes y expansion de eventos repetidos. Sin Flutter ni red.
library;

DateTime _d(DateTime x) => DateTime(x.year, x.month, x.day);

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Plantilla de custodia. [cycle] es la secuencia de dias: true = progenitor A
/// (quien configura), false = el otro. null cuando el regimen ya existe en el
/// servidor (semanas alternas, 5-2-2-5, dias fijos).
class CustodyTemplate {
  final String id;
  final String label;
  final String description;
  final String arrangementType;
  final List<bool>? cycle;
  final bool needsReferenceDate;

  const CustodyTemplate({
    required this.id,
    required this.label,
    required this.description,
    required this.arrangementType,
    this.cycle,
    this.needsReferenceDate = true,
  });
}

List<bool> _cycle(String s) => [for (final c in s.split('')) c == 'A'];

final List<CustodyTemplate> custodyTemplates = [
  CustodyTemplate(
    id: 'alternating_weeks',
    label: 'Semana con cada uno',
    description: '7 días contigo y 7 días con el otro progenitor, alternando',
    arrangementType: 'alternating_weeks',
    cycle: _cycle('AAAAAAABBBBBBB'),
  ),
  CustodyTemplate(
    id: '2_2_3',
    label: '2-2-3',
    description: 'Ciclo de 14 días: 2 contigo, 2 con el otro, 3 contigo, 2 y 2, 3 con el otro',
    arrangementType: 'custom',
    cycle: _cycle('AABBAAABBAABBB'),
  ),
  CustodyTemplate(
    id: '3_4_4_3',
    label: '3-4-4-3',
    description: 'Ciclo de 14 días: 3 contigo, 4 con el otro, 4 contigo, 3 con el otro',
    arrangementType: 'custom',
    cycle: _cycle('AAABBBBAAAABBB'),
  ),
  CustodyTemplate(
    id: '5_2_2_5',
    label: '5-2-2-5',
    description: 'Ciclo de 14 días: 5 contigo, 2 con el otro, 2 contigo, 5 con el otro',
    arrangementType: '5_2_2_5',
    cycle: _cycle('AAAAABBAABBBBB'),
  ),
  CustodyTemplate(
    id: 'eow',
    label: 'Fines de semana alternos',
    description: 'Tú tienes viernes a domingo cada 2 semanas; el resto, el otro progenitor',
    arrangementType: 'custom',
    cycle: _cycle('AAABBBBBBBBBBB'),
  ),
  const CustodyTemplate(
    id: 'fixed_days',
    label: 'Días fijos de la semana',
    description: 'Días específicos de la semana para cada progenitor',
    arrangementType: 'fixed_days',
    needsReferenceDate: false,
  ),
  CustodyTemplate(
    id: 'custom_cycle',
    label: 'Personalizado',
    description: 'Arma tu propio ciclo de 14 días día por día',
    arrangementType: 'custom',
    cycle: _cycle('AAAAAAABBBBBBB'),
  ),
];

CustodyTemplate? templateById(String id) {
  for (final t in custodyTemplates) {
    if (t.id == id) return t;
  }
  return null;
}

/// Config para enviar al servidor segun la plantilla. Los regimenes nuevos se
/// guardan como type 'custom' con el ciclo dentro de config (el servidor ya
/// conserva claves extra); asi funcionan sin cambios de API.
Map<String, dynamic> configForTemplate(
  CustodyTemplate t, {
  required String? userId,
  required DateTime reference,
  List<bool>? customCycle,
}) {
  final ref = ymd(reference);
  if (t.arrangementType == 'alternating_weeks' || t.arrangementType == '5_2_2_5') {
    return {'reference_date': ref, 'parent_a_user_id': userId};
  }
  final cycle = customCycle ?? t.cycle!;
  return {
    'pattern': t.id,
    'description': t.label,
    'cycle': [for (final c in cycle) c ? 1 : 0],
    'reference_date': ref,
    'parent_a_user_id': userId,
  };
}

/// Nombre del regimen para mostrar.
String arrangementLabel(Map<String, dynamic>? arr) {
  if (arr == null) return 'Sin régimen';
  final type = (arr['arrangementType'] ?? arr['arrangement_type'])?.toString() ?? '';
  final cfg = arr['config'];
  if (type == 'custom' && cfg is Map && cfg['pattern'] != null) {
    final t = templateById(cfg['pattern'].toString());
    if (t != null) return t.label;
  }
  switch (type) {
    case 'alternating_weeks':
      return 'Semana con cada uno';
    case 'fixed_days':
      return 'Días fijos';
    case '5_2_2_5':
      return '5-2-2-5';
    case 'custom':
      return 'Personalizado';
    case 'flexible':
      return 'Flexible';
  }
  return 'Régimen acordado';
}

/// Patron propio de un hijo (config.child_patterns[childId]) o null si sigue el familiar.
Map<String, dynamic>? childPattern(Map cfg, String childId) {
  final all = cfg['child_patterns'];
  final own = all is Map ? all[childId] : null;
  return own is Map ? Map<String, dynamic>.from(own) : null;
}

/// true si algun hijo tiene un regimen propio en [arr].
bool hasChildPatterns(Map<String, dynamic>? arr) {
  final cfg = arr?['config'];
  final all = cfg is Map ? cfg['child_patterns'] : null;
  return all is Map && all.isNotEmpty;
}

/// Config con el patron de [childId] agregado/reemplazado; el resto se conserva.
Map<String, dynamic> configWithChildPattern(
  Map<String, dynamic> cfg,
  String childId,
  Map<String, dynamic> pattern,
) {
  final all = cfg['child_patterns'] is Map
      ? Map<String, dynamic>.from(cfg['child_patterns'] as Map)
      : <String, dynamic>{};
  all[childId] = pattern;
  return {...cfg, 'child_patterns': all};
}

/// Patron de un hijo a partir de una plantilla: siempre un ciclo (type custom).
/// Dias fijos se convierte a ciclo de 7 dias desde un lunes.
Map<String, dynamic> childPatternForTemplate(
  CustodyTemplate t, {
  required DateTime reference,
  List<bool>? customCycle,
  List<int> aDays = const [],
}) {
  if (t.id == 'fixed_days') {
    return {
      'arrangement_type': 'custom',
      'pattern': t.id,
      'cycle': [for (var i = 1; i <= 7; i++) aDays.contains(i) ? 1 : 0],
      'reference_date': '2026-01-05', // lunes
    };
  }
  final cycle = customCycle ?? t.cycle!;
  return {
    'arrangement_type': 'custom',
    'pattern': t.id,
    'cycle': [for (final c in cycle) c ? 1 : 0],
    'reference_date': ymd(reference),
  };
}

/// true = progenitor A tiene el dia, false = el otro, null = sin turno fijo.
/// Solo patron base (sin festivos ni intercambios).
bool? parentAHasDay(Map<String, dynamic>? arr, DateTime day, {String? childId}) {
  if (arr == null || arr['status'] != 'active') return null;
  var type = (arr['arrangementType'] ?? arr['arrangement_type'])?.toString() ?? '';
  final raw = arr['config'];
  if (raw is! Map) return null;
  var cfg = Map<String, dynamic>.from(raw);
  // Regimen por hijo: config.child_patterns[childId] reemplaza el patron familiar.
  final own = childId == null ? null : childPattern(cfg, childId);
  if (own != null) {
    type = own['arrangement_type']?.toString() ?? type;
    cfg = {...cfg, ...own}..remove('arrangement_type');
  }

  if (type == 'fixed_days') {
    final aDays = (cfg['parent_a_days'] as List?)?.cast<num>() ?? const [];
    final bDays = (cfg['parent_b_days'] as List?)?.cast<num>() ?? const [];
    if (aDays.contains(day.weekday)) return true;
    if (bDays.contains(day.weekday)) return false;
    // Dia no asignado: si A tiene dias definidos, el resto es del otro.
    return aDays.isEmpty ? null : false;
  }

  final ref = DateTime.tryParse('${cfg['reference_date'] ?? ''}');
  if (ref == null) return null;
  final diff = DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(ref.year, ref.month, ref.day))
      .inDays;

  switch (type) {
    case 'alternating_weeks':
      return (((diff / 7).floor() % 2) + 2) % 2 == 0;
    case '5_2_2_5':
      final d = ((diff % 14) + 14) % 14;
      return d <= 4 || (d >= 7 && d <= 8);
    case 'custom':
      final cyc = cfg['cycle'];
      if (cyc is! List || cyc.isEmpty) return null;
      final n = cyc.length;
      final i = ((diff % n) + n) % n;
      return cyc[i] == 1 || cyc[i] == true;
  }
  return null;
}

/// Quien tiene la custodia de cada dia, ya con festivos e intercambios.
enum DayOwner { me, other, none }

class CustodyResolver {
  final Map<String, dynamic>? arrangement;

  /// id del usuario actual; parent_a_user_id decide si A soy yo.
  final String? myUserId;
  final List<Map<String, dynamic>> holidays;
  final List<dynamic> swaps;

  /// Hijo del que se calcula el turno; null = todos (conmigo si al menos un hijo esta conmigo).
  final String? childId;
  final List<String> childIds;

  const CustodyResolver({
    required this.arrangement,
    required this.myUserId,
    this.holidays = const [],
    this.swaps = const [],
    this.childId,
    this.childIds = const [],
  });

  bool get _aIsMe {
    final cfg = arrangement?['config'];
    final a = cfg is Map ? cfg['parent_a_user_id']?.toString() : null;
    return a == null || a == myUserId;
  }

  Map<String, dynamic>? holidayOn(DateTime day) {
    final s = ymd(day);
    for (final h in holidays) {
      final a = h['start_date']?.toString();
      final b = h['end_date']?.toString();
      if (a != null && b != null && s.compareTo(a) >= 0 && s.compareTo(b) <= 0) {
        return h;
      }
    }
    return null;
  }

  /// Intercambio aceptado que toca [day] (como fecha original o propuesta).
  Map<String, dynamic>? swapOn(DateTime day) {
    final s = ymd(day);
    for (final raw in swaps) {
      if (raw is! Map || raw['status'] != 'accepted') continue;
      if (raw['original_date']?.toString() == s ||
          raw['proposed_date']?.toString() == s) {
        return Map<String, dynamic>.from(raw);
      }
    }
    return null;
  }

  /// true = el festivo es mio. Ver [holidayIsMine].
  bool? holidayMine(Map<String, dynamic> h) =>
      holidayIsMine(h, arrangement: arrangement, myUserId: myUserId);

  DayOwner _patternOwner(DateTime day, String? child) {
    final base = parentAHasDay(arrangement, day, childId: child);
    if (base == null) return DayOwner.none;
    var mine = _aIsMe ? base : !base;
    if (swapOn(day) != null) mine = !mine;
    return mine ? DayOwner.me : DayOwner.other;
  }

  DayOwner ownerOn(DateTime day) {
    final h = holidayOn(day);
    if (h != null) {
      final m = holidayMine(h);
      if (m == null) return DayOwner.none;
      return m ? DayOwner.me : DayOwner.other;
    }
    if (childId == null && childIds.isNotEmpty && hasChildPatterns(arrangement)) {
      final all = [for (final c in childIds) _patternOwner(day, c)];
      if (all.contains(DayOwner.me)) return DayOwner.me;
      if (all.contains(DayOwner.other)) return DayOwner.other;
      return DayOwner.none;
    }
    return _patternOwner(day, childId);
  }
}

/// Dueno real de un festivo: true = yo, false = el otro, null = sin dato.
/// assigned_to: 'user:ID' (por nombre), 'parentA'/'parentB' (progenitor A/B del
/// regimen, no quien lo ve) o regla por anio even_a_odd_b / even_b_odd_a.
bool? holidayIsMine(
  Map<String, dynamic> h, {
  required Map<String, dynamic>? arrangement,
  required String? myUserId,
}) {
  final cfg = arrangement?['config'];
  final a = cfg is Map ? cfg['parent_a_user_id']?.toString() : null;
  final aIsMe = a == null || a == myUserId;
  final v = (h['assigned_to'] ?? 'parentA').toString();
  if (v.startsWith('user:')) return v.substring(5) == myUserId;
  if (v == 'parentA') return aIsMe;
  if (v == 'parentB') return !aIsMe;
  if (v != 'even_a_odd_b' && v != 'even_b_odd_a') return null;
  final s = '${h['start_date'] ?? ''}';
  final year = s.length >= 4 ? int.tryParse(s.substring(0, 4)) : null;
  if (year == null) return null;
  final aGets = (v == 'even_a_odd_b') == year.isEven;
  return aGets ? aIsMe : !aIsMe;
}

/// Texto de la asignacion de un festivo con el nombre del padre real.
String holidayAssignmentLabel(
  Map<String, dynamic> h, {
  required Map<String, dynamic>? arrangement,
  required String? myUserId,
  required String myName,
  required String otherName,
}) {
  final cfg = arrangement?['config'];
  final a = cfg is Map ? cfg['parent_a_user_id']?.toString() : null;
  final aIsMe = a == null || a == myUserId;
  final aName = aIsMe ? myName : otherName;
  final bName = aIsMe ? otherName : myName;
  final v = (h['assigned_to'] ?? 'parentA').toString();
  if (v.startsWith('user:')) return v.substring(5) == myUserId ? myName : otherName;
  switch (v) {
    case 'parentA':
      return aName;
    case 'parentB':
      return bName;
    case 'even_a_odd_b':
      return 'Años pares: $aName / impares: $bName';
    case 'even_b_odd_a':
      return 'Años pares: $bName / impares: $aName';
  }
  return 'Compartido';
}

/// Noches del mes por progenitor.
class OvernightSummary {
  final int mine;
  final int other;
  final int unassigned;

  const OvernightSummary(this.mine, this.other, this.unassigned);

  int get assigned => mine + other;
  int get total => mine + other + unassigned;

  /// Porcentaje entero sobre las noches con turno; el otro es el complemento
  /// para que siempre sumen 100.
  int get minePct => assigned == 0 ? 0 : (mine * 100 / assigned).round();
  int get otherPct => assigned == 0 ? 0 : 100 - minePct;
}

OvernightSummary monthOvernights(CustodyResolver r, DateTime month) {
  final n = DateTime(month.year, month.month + 1, 0).day;
  var m = 0, o = 0, u = 0;
  for (var i = 1; i <= n; i++) {
    switch (r.ownerOn(DateTime(month.year, month.month, i))) {
      case DayOwner.me:
        m++;
      case DayOwner.other:
        o++;
      case DayOwner.none:
        u++;
    }
  }
  return OvernightSummary(m, o, u);
}

// ── Eventos ────────────────────────────────────────────────────────────────

bool isEventCancelled(Map e) => e['status']?.toString() == 'cancelled';

DateTime? eventDate(Map e) =>
    DateTime.tryParse('${e['eventDate'] ?? e['date'] ?? ''}');

/// Repeticion: 'weekly' | 'biweekly' | 'monthly' | null.
String? eventRecurrence(Map e) {
  final r = e['recurrence']?.toString();
  return (r == 'weekly' || r == 'biweekly' || r == 'monthly') ? r : null;
}

/// Fechas (YYYY-MM-DD) canceladas de una serie repetida.
Set<String> recurrenceExceptions(Map e) {
  final r = e['recurrenceExceptions'];
  return r is List ? {for (final x in r) x.toString()} : <String>{};
}

String recurrenceLabel(String? r) {
  switch (r) {
    case 'weekly':
      return 'Cada semana';
    case 'biweekly':
      return 'Cada 2 semanas';
    case 'monthly':
      return 'Cada mes';
  }
  return 'No se repite';
}

/// Ocurrencias de [e] dentro de [from, to] (inclusive). Un evento sin
/// repeticion devuelve su fecha si cae en el rango.
List<DateTime> occurrencesOf(Map e, DateTime from, DateTime to) {
  final start = eventDate(e);
  if (start == null) return const [];
  final s = _d(start), a = _d(from), b = _d(to);
  final rec = eventRecurrence(e);
  final out = <DateTime>[];
  if (rec == null) {
    if (!s.isBefore(a) && !s.isAfter(b)) out.add(s);
    return out;
  }
  final skip = recurrenceExceptions(e);
  var i = 0;
  while (i < 400) {
    final cur = rec == 'monthly'
        ? DateTime(s.year, s.month + i, s.day)
        : s.add(Duration(days: i * (rec == 'weekly' ? 7 : 14)));
    // Mes sin ese dia (31 -> 1): se omite.
    if (rec == 'monthly' && cur.day != s.day) {
      i++;
      continue;
    }
    if (cur.isAfter(b)) break;
    if (!cur.isBefore(a) && !skip.contains(ymd(cur))) out.add(cur);
    i++;
  }
  return out;
}

/// Eventos (no cancelados) que ocurren el dia [day], con repeticion.
List<Map<String, dynamic>> eventsOnDay(List<dynamic> events, DateTime day) {
  final d = _d(day);
  return [
    for (final e in events)
      if (e is Map &&
          !isEventCancelled(e) &&
          occurrencesOf(e, d, d).isNotEmpty)
        Map<String, dynamic>.from(e),
  ];
}

/// Eventos cancelados ordenados por fecha descendente.
List<Map<String, dynamic>> cancelledEvents(List<dynamic> events) {
  final list = [
    for (final e in events)
      if (e is Map && isEventCancelled(e)) Map<String, dynamic>.from(e),
  ];
  list.sort((a, b) =>
      (eventDate(b) ?? DateTime(0)).compareTo(eventDate(a) ?? DateTime(0)));
  return list;
}

/// Filtra por hijo; childId null = todos.
List<dynamic> eventsForChild(List<dynamic> events, String? childId) {
  if (childId == null) return events;
  return [
    for (final e in events)
      if (e is Map && e['childId']?.toString() == childId) e,
  ];
}

/// Limite de respuesta: 24 h antes de la medianoche LOCAL del dia pedido.
/// Si no hay original_date, cae al expires_at del servidor (UTC).
DateTime? swapDeadline(Map swap) {
  final od = DateTime.tryParse(swap['original_date']?.toString() ?? '');
  if (od != null) {
    final day = DateTime(od.year, od.month, od.day);
    return day.subtract(const Duration(hours: 24));
  }
  final raw = swap['expires_at']?.toString();
  if (raw == null) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

/// expires_at (ISO UTC) que se envia al crear la solicitud: el mismo instante que
/// muestra swapDeadline. Null si ya paso (el servidor aplica su regla de respaldo).
String? swapExpiresAtPayload(String originalDate, {DateTime? now}) {
  final d = swapDeadline({'original_date': originalDate});
  if (d == null || !d.isAfter(now ?? DateTime.now())) return null;
  return d.toUtc().toIso8601String();
}

// ── Tipos de actividad (solo presentacion) ──────────────────────────────

enum ActivityKind { custodia, visita, entrega, evento }

String activityLabel(ActivityKind k) => switch (k) {
      ActivityKind.custodia => 'Custodia',
      ActivityKind.visita => 'Visita',
      ActivityKind.entrega => 'Entrega',
      ActivityKind.evento => 'Evento',
    };

String _fold(String s) => s
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u');

/// Usa el tipo guardado por el API (`type`); si falta (eventos viejos), se deduce del titulo.
ActivityKind eventKind(Map<String, dynamic> event) {
  final stored = ActivityKind.values.where((k) => k.name == event['type']);
  if (stored.isNotEmpty) return stored.first;
  return inferEventKind((event['title'] ?? '').toString());
}

ActivityKind inferEventKind(String title) {
  final t = _fold(title);
  if (RegExp(r'entrega|recoger|recojo|recoge|intercambio|devolver|regreso|cambio de turno').hasMatch(t)) {
    return ActivityKind.entrega;
  }
  if (t.contains('visita') || t.contains('convivencia') || t.contains('paseo')) {
    return ActivityKind.visita;
  }
  return ActivityKind.evento;
}

// ── Hora/lugar de intercambio (config jsonb del regimen, sin migracion) ─────

final _handoverTimeRe = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

bool isValidHandoverTime(String? v) => v != null && _handoverTimeRe.hasMatch(v);

Map<String, dynamic>? _cfgOf(Map<String, dynamic>? arr) {
  final c = arr?['config'];
  return c is Map ? Map<String, dynamic>.from(c) : null;
}

/// handover_time (HH:mm) del regimen, null si falta o no es valida (nunca se inventa).
String? handoverTimeOf(Map<String, dynamic>? arr) {
  final v = _cfgOf(arr)?['handover_time']?.toString().trim();
  return isValidHandoverTime(v) ? v : null;
}

String? handoverPlaceOf(Map<String, dynamic>? arr) {
  final v = _cfgOf(arr)?['handover_place']?.toString().trim();
  return (v == null || v.isEmpty) ? null : v;
}

/// Copia de [cfg] con hora/lugar de intercambio; null o vacio los quita.
Map<String, dynamic> withHandover(
  Map<String, dynamic> cfg, {
  String? time,
  String? place,
}) {
  final out = Map<String, dynamic>.from(cfg)
    ..remove('handover_time')
    ..remove('handover_place');
  if (isValidHandoverTime(time)) out['handover_time'] = time;
  final p = place?.trim();
  if (p != null && p.isNotEmpty) {
    out['handover_place'] = p.length > 120 ? p.substring(0, 120) : p;
  }
  return out;
}

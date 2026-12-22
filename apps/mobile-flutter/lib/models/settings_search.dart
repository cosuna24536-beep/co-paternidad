/// Indice buscable de Ajustes de Familia. Cada entrada apunta a una seccion
/// de la pantalla (el destino se resuelve por `id` con un ancla de scroll).
/// A donde lleva un resultado: seccion de Ajustes (ancla) o una pantalla real.
enum SettingsDestination { anchor, school, medical, documents }

class SettingsSearchEntry {
  final String id;
  final SettingsDestination destination;
  final String title;
  final String group;
  final List<String> keywords;

  /// Solo existe cuando la familia ya esta configurada.
  final bool requiresFamily;

  const SettingsSearchEntry({
    required this.id,
    required this.title,
    required this.group,
    required this.keywords,
    this.requiresFamily = false,
    this.destination = SettingsDestination.anchor,
  });
}

const List<SettingsSearchEntry> settingsSearchEntries = [
  SettingsSearchEntry(
    id: 'familia',
    title: 'Administración de Familia',
    group: 'Familia',
    keywords: ['espacio familiar', 'familia', 'configurar', 'unirme'],
  ),
  SettingsSearchEntry(
    id: 'hijos',
    title: 'Hijos registrados',
    group: 'Familia',
    keywords: [
      'hijo',
      'hija',
      'niño',
      'niña',
      'editar datos',
      'quitar',
      'fecha de nacimiento',
      'registrar',
    ],
    requiresFamily: true,
  ),
  SettingsSearchEntry(
    id: 'miembros',
    title: 'Miembros en este espacio',
    group: 'Familia',
    keywords: ['otro progenitor', 'co-padre', 'copadre', 'padre', 'madre', 'tutor', 'miembros'],
    requiresFamily: true,
  ),
  SettingsSearchEntry(
    id: 'invitar',
    title: 'Invitar a la familia / Otro progenitor',
    group: 'Familia',
    keywords: [
      'invitar',
      'invitación',
      'código',
      'enlace',
      'whatsapp',
      'compartir',
    ],
    requiresFamily: true,
  ),
  SettingsSearchEntry(
    id: 'regimen',
    title: 'Régimen y Días Festivos',
    group: 'Familia',
    keywords: [
      'custodia',
      'régimen',
      'festivos',
      'alternancia',
      'turnos',
      'vacaciones',
    ],
    requiresFamily: true,
  ),
  SettingsSearchEntry(
    id: 'cambiar_familia',
    title: 'Cambiar o unirte a otro espacio familiar',
    group: 'Familia',
    keywords: ['unirse', 'otra familia', 'código de 8 caracteres', 'cambiar'],
    requiresFamily: true,
  ),
  SettingsSearchEntry(
    id: 'suscripcion',
    title: 'Suscripción y plan',
    group: 'Suscripción',
    keywords: [
      'plan',
      'plus',
      'esencial',
      'prueba gratis',
      'precio',
      'pago',
      'dividir costo',
      '50/50',
      'cancelar',
    ],
  ),
  SettingsSearchEntry(
    id: 'reportes',
    title: 'Exportar Reporte de Gastos (PDF)',
    group: 'Reportes y documentación',
    keywords: [
      'reporte',
      'gastos',
      'pdf',
      'exportar',
      'descargar',
      'imprimir',
      'abogado',
      'expediente',
    ],
  ),
  SettingsSearchEntry(
    id: 'expediente',
    title: 'Expediente de Custodia y Turnos (PDF)',
    group: 'Reportes y documentación',
    keywords: [
      'bitácora',
      'entregas',
      'acuerdos',
      'sello',
      'hash',
      'sha-256',
      'historial',
    ],
  ),
  SettingsSearchEntry(
    id: 'checkin',
    title: 'Registro de entrega y recepción',
    group: 'Funciones familiares',
    keywords: [
      'check-in',
      'checkin',
      'llegada',
      'punto de encuentro',
      'confirmación',
      'ubicación',
      'interruptor',
    ],
  ),
  SettingsSearchEntry(
    id: 'escuela',
    title: 'Escuela: avisos, tareas y contactos',
    group: 'Expediente',
    keywords: [
      'escuela',
      'colegio',
      'maestra',
      'maestro',
      'tarea',
      'boleta',
      'calificaciones',
      'uniforme',
    ],
    requiresFamily: true,
    destination: SettingsDestination.school,
  ),
  SettingsSearchEntry(
    id: 'medicamentos',
    title: 'Medicamentos y salud',
    group: 'Expediente',
    keywords: [
      'medicamento',
      'medicina',
      'receta',
      'alergia',
      'vacuna',
      'cita medica',
      'pediatra',
      'salud',
      'sintoma',
    ],
    requiresFamily: true,
    destination: SettingsDestination.medical,
  ),
  SettingsSearchEntry(
    id: 'documentos',
    title: 'Documentos frecuentes (acta, convenio, CURP)',
    group: 'Expediente',
    keywords: [
      'documento',
      'acta',
      'nacimiento',
      'convenio',
      'sentencia',
      'curp',
      'legal',
      'boveda',
      'identificacion',
    ],
    requiresFamily: true,
    destination: SettingsDestination.documents,
  ),
];

/// Minusculas y sin acentos para comparar ("Régimen" == "regimen").
String normalizeSearchText(String input) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final lower = input.toLowerCase().trim();
  final buf = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf.toString();
}

/// Entradas que contienen todas las palabras de [query] en titulo, grupo o
/// palabras clave. Consulta vacia devuelve lista vacia.
List<SettingsSearchEntry> filterSettingsEntries(
  String query, {
  required bool hasFamily,
  List<SettingsSearchEntry> entries = settingsSearchEntries,
}) {
  final terms = normalizeSearchText(
    query,
  ).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (terms.isEmpty) return const [];
  return [
    for (final e in entries)
      if ((!e.requiresFamily || hasFamily) &&
          _matchesAll(
            normalizeSearchText(
              '${e.title} ${e.group} ${e.keywords.join(' ')}',
            ),
            terms,
          ))
        e,
  ];
}

bool _matchesAll(String haystack, List<String> terms) =>
    terms.every(haystack.contains);

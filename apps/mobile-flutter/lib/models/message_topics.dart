/// Clasificacion LOCAL y transparente de mensajes por tema. No usa red ni IA.
/// Conservadora: sin coincidencia = sin tema (siempre visible en "Todos").
enum MessageTopic { custodia, gastos, salud, escuela, documentos }

String messageTopicLabel(MessageTopic t) => switch (t) {
  MessageTopic.custodia => 'Custodia',
  MessageTopic.gastos => 'Gastos',
  MessageTopic.salud => 'Salud',
  MessageTopic.escuela => 'Escuela',
  MessageTopic.documentos => 'Documentos',
};

/// Palabras clave visibles y testeables. Se comparan sin acentos ni
/// mayusculas, como raiz de palabra (inicio de palabra).
const Map<MessageTopic, List<String>> kMessageTopicKeywords = {
  MessageTopic.custodia: [
    'custodia',
    'entrega',
    'recoger',
    'recojo',
    'recogida',
    'fin de semana',
    'vacaciones',
    'intercambio',
    'turno',
    'visita',
    'convivencia',
  ],
  MessageTopic.gastos: [
    'gasto',
    'pago',
    'pagar',
    'pague',
    'transferencia',
    'deposito',
    'dinero',
    'reembolso',
    'colegiatura',
    'mensualidad',
    'cuota',
    'ticket',
    'factura',
    r'$',
  ],
  MessageTopic.salud: [
    'medico',
    'doctor',
    'pediatra',
    'cita medica',
    'fiebre',
    'medicina',
    'medicamento',
    'vacuna',
    'alergia',
    'hospital',
    'enfermo',
    'dentista',
    'receta',
  ],
  MessageTopic.escuela: [
    'escuela',
    'colegio',
    'tarea',
    'maestra',
    'maestro',
    'profesor',
    'profesora',
    'examen',
    'junta',
    'uniforme',
    'boleta',
    'calificacion',
    'clases',
  ],
  MessageTopic.documentos: [
    'documento',
    'acta',
    'curp',
    'pasaporte',
    'convenio',
    'sentencia',
    'comprobante',
    'contrato',
    'firma',
    'pdf',
    'certificado',
    'expediente',
  ],
};

String foldText(String s) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñ';
  const to = 'aaaaaeeeeiiiiooooouuuun';
  final buf = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf.toString();
}

bool _hasKeyword(String folded, String kw) {
  if (kw == r'$') return folded.contains(r'$');
  final re = RegExp('(^|[^a-z0-9])${RegExp.escape(kw)}');
  return re.hasMatch(folded);
}

/// Temas de un texto (puede tener varios o ninguno).
Set<MessageTopic> classifyMessage(String text) {
  final folded = foldText(text);
  return {
    for (final e in kMessageTopicKeywords.entries)
      if (e.value.any((k) => _hasKeyword(folded, k))) e.key,
  };
}

String messageContent(dynamic msg) => (msg['content'] ?? '').toString();

/// Filtra por tema (null = todos) y por texto de busqueda (vacio = sin
/// busqueda). Nunca modifica ni elimina mensajes: solo devuelve una vista.
List<dynamic> filterMessages(
  List<dynamic> messages, {
  MessageTopic? topic,
  String query = '',
}) {
  final q = foldText(query.trim());
  return [
    for (final m in messages)
      if ((topic == null ||
              classifyMessage(messageContent(m)).contains(topic)) &&
          (q.isEmpty || foldText(messageContent(m)).contains(q)))
        m,
  ];
}

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Fecha y hora siempre visibles: "21 dic 2026, 14:05".
String messageStamp(DateTime local) =>
    '${local.day} ${_meses[local.month - 1]} ${local.year}, '
    '${local.hour.toString().padLeft(2, '0')}:'
    '${local.minute.toString().padLeft(2, '0')}';

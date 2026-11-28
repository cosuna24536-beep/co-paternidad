export interface LocalAiResponse {
  text: string;
  suggestedDraft?: string;
  followUpPrompts: string[];
}

function normalizeText(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

const FOLLOW_UP_POOL: string[] = [
  '¿Cómo cerramos la liquidación de los $1,850 MXN?',
  'Redacta un mensaje amable para confirmar el jueves 26',
  '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
  '¿Cómo acordar un cambio de horario sin fricciones?',
  'Recuérdame los horarios del intercambio del lunes',
  'Mensaje breve para compartir la cita dental de Sofía',
  '¿Cómo organizar los comprobantes de gastos 50/50?',
  'Checklist rápida antes de que Carlos recoja a los niños',
  '¿Cómo organizo la semana?',
  'Redacta un mensaje amable sobre el intercambio',
  '¿Qué conviene incluir en la mochila de intercambio?',
  'Ideas para llevar los gastos 50/50 con claridad',
];

export function pickDistinctFollowUps(
  preferred: string[],
  previousPrompts: string[],
  lastUserPrompt: string,
  count = 3
): string[] {
  const excluded = new Set([
    ...previousPrompts.map(normalizeText),
    normalizeText(lastUserPrompt),
  ]);

  const result: string[] = [];
  const seen = new Set<string>();

  const tryAdd = (candidate: string) => {
    const key = normalizeText(candidate);
    if (!key || excluded.has(key) || seen.has(key)) return;
    seen.add(key);
    result.push(candidate);
  };

  for (const item of preferred) {
    tryAdd(item);
    if (result.length >= count) return result;
  }

  for (const item of FOLLOW_UP_POOL) {
    tryAdd(item);
    if (result.length >= count) return result;
  }

  return result;
}

export function generateLocalCoparentingReply(prompt: string): LocalAiResponse {
  const n = normalizeText(prompt);

  const asksScheduleChange =
    /\bcambio\b/.test(n) ||
    n.includes('cambiar') ||
    n.includes('ajustar') ||
    n.includes('friccion') ||
    n.includes('acordar');

  const asksExchangeSchedule =
    !asksScheduleChange &&
    (n.includes('horarios') ||
      (n.includes('horario') && (n.includes('intercambio') || n.includes('lunes'))) ||
      (n.includes('recuerdame') && (n.includes('intercambio') || n.includes('lunes'))));

  if (asksExchangeSchedule) {
    return {
      text:
        'Aquí tienes los horarios de los próximos intercambios de Sofía y Mateo:\n\n' +
        '• Lunes 23 de noviembre · 6:00 p.m.: Carlos recoge a los niños en la Puerta Norte de la Escuela Primaria Benito Juárez (salen del taller a las 5:50 p.m.).\n' +
        '• Jueves 26 de noviembre · 6:00 p.m.: Papá entrega a los niños con Mamá en Casa de Mamá.\n' +
        '• Lunes 30 de noviembre · 6:00 p.m.: siguiente intercambio en la Puerta Norte de la escuela (Carlos recoge a los niños; incluir tenis de natación de Sofía).',
      followUpPrompts: [
        'Checklist rápida antes de que Carlos recoja a los niños',
        'Redacta un mensaje amable para confirmar el jueves 26',
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
      ],
    };
  }

  if (asksScheduleChange) {
    return {
      text:
        'Cuando necesiten ajustar un horario de custodia, ayuda mucho seguir tres pasos sencillos:\n\n' +
        '1. Avisar con tiempo con un mensaje corto indicando fecha y motivo.\n' +
        '2. Confirmar el acuerdo por escrito en Mensajes y anotarlo en el Calendario.\n' +
        '3. Preparar con anticipación la mochila, la chamarra y la tarea para la entrega.',
      suggestedDraft:
        'Hola Carlos, ¿cómo estás? Quería preguntarte con tiempo si podríamos ajustar el horario de entrega esta semana por un pendiente familiar. Te propongo confirmarlo por aquí y dejarlo anotado en el calendario para que Sofía y Mateo sigan con su rutina tranquila. ¿Cómo ves?',
      followUpPrompts: [
        'Recuérdame los horarios del intercambio del lunes',
        '¿Cómo organizar los comprobantes de gastos 50/50?',
        'Mensaje breve para compartir la cita dental de Sofía',
      ],
    };
  }

  if (n.includes('jueves') || n.includes('26') || n.includes('regres')) {
    return {
      text:
        'Para el regreso del jueves 26 a las 6:00 p.m. en Casa de Mamá, conviene recordar con calma tres puntos: mochilas completas, uniforme de deportes y la chamarra azul marino de Mateo. Aquí tienes un mensaje listo:',
      suggestedDraft:
        'Hola Carlos, ¡gracias por estos días con los niños! Solo para confirmar el jueves 26 a las 6:00 p.m. aquí en casa. ¿Me ayudas a que regresen las mochilas, el uniforme de deportes y la chamarra azul de Mateo? ¡Gracias!',
      followUpPrompts: [
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
        '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
        '¿Cómo acordar un cambio de horario sin fricciones?',
      ],
    };
  }

  if (n.includes('dental') || n.includes('cita') || n.includes('salud') || n.includes('pediatra')) {
    return {
      text:
        'Sofía tiene su limpieza dental preventiva el jueves 10 de diciembre a las 5:00 p.m. en Clínica Sonrisas del Valle, y Mateo tiene su control pediátrico con la Dra. Valeria Mendoza el 16 de enero. Te propongo este mensaje amable para avisarle a Carlos:',
      suggestedDraft:
        'Hola Carlos, te comparto que la limpieza dental de Sofía quedó para el jueves 10 de diciembre a las 5:00 p.m. en Clínica Sonrisas del Valle. Si gustas acompañarnos o prefieres que te cuente saliendo, dime con confianza.',
      followUpPrompts: [
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
        '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
        'Redacta un mensaje amable para confirmar el jueves 26',
      ],
    };
  }

  if (
    n.includes('mochila') ||
    n.includes('empac') ||
    n.includes('checklist') ||
    (n.includes('llevar') && !n.includes('gasto') && !n.includes('50/50'))
  ) {
    return {
      text:
        'Para que el intercambio de mañana lunes a las 6:00 p.m. salga sin prisas, te recomiendo revisar esta lista básica:\n\n' +
        '1. Mochilas de Sofía y Mateo con tareas firmadas (fracciones y sílabas).\n' +
        '2. Chamarra azul marino de Mateo y suéter para las tardes frescas de noviembre.\n' +
        '3. Loncheras y termos marcados con su nombre.\n' +
        '4. Recordatorio de natación de Sofía para el martes por la tarde.',
      followUpPrompts: [
        '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
        'Redacta un mensaje amable para confirmar el jueves 26',
        '¿Cómo organizar los comprobantes de gastos 50/50?',
      ],
    };
  }

  if (
    n.includes('escuela') ||
    n.includes('tarea') ||
    n.includes('escolar') ||
    n.includes('natacion') ||
    n.includes('pendiente')
  ) {
    return {
      text:
        'Esto es lo principal de la escuela esta semana para Sofía (4.º B) y Mateo (1.º A):\n\n' +
        '• Lunes 23: taller de lectura de Sofía (4:30 p.m.) y taller de arte de Mateo (4:00 p.m.); salen a las 5:50 p.m.\n' +
        '• Martes 24: Sofía entrega el dibujo y resumen de su primer libro y tiene natación a las 5:00 p.m.; Mateo lleva pants escolar.\n' +
        '• Miércoles 25: Mateo entrega su tarea de contar del 1 al 50 con dibujos.\n' +
        '• Jueves 26: Sofía lleva 3 hojas secas para su herbario de Ciencias Naturales.',
      suggestedDraft:
        'Hola Carlos, te dejo el dato rápido de esta semana: mañana martes Sofía tiene natación a las 5:00 p.m. y entrega su resumen del libro, y Mateo lleva pants escolar. ¡Gracias por apoyarlos con sus tareas!',
      followUpPrompts: [
        'Redacta un mensaje amable para confirmar el jueves 26',
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
        'Checklist rápida antes de que Carlos recoja a los niños',
      ],
    };
  }

  if (n.includes('semana') || n.includes('organizo')) {
    return {
      text:
        'Aquí tienes una propuesta práctica para organizar esta semana con Sofía y Mateo:\n\n' +
        '• Domingo por la noche: revisar juntos mochilas, tareas firmadas y chamarras para dejarlas junto a la puerta.\n' +
        '• Lunes 23 (6:00 p.m.): Carlos los recoge en la Puerta Norte de la escuela. Conviene confirmar en la mañana si hubo algún aviso escolar.\n' +
        '• Martes 24: Sofía tiene natación a las 5:00 p.m. y entrega de su resumen del libro.\n' +
        '• Jueves 26 (6:00 p.m.): regresan a casa contigo; anota en Tareas recordar la chamarra azul de Mateo.',
      followUpPrompts: [
        '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
        'Redacta un mensaje amable para confirmar el jueves 26',
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
      ],
    };
  }

  if (
    n.includes('gasto') ||
    n.includes('50/50') ||
    n.includes('dinero') ||
    n.includes('liquid') ||
    n.includes('1,850') ||
    n.includes('1850') ||
    n.includes('comprobante')
  ) {
    return {
      text:
        'En noviembre llevan 4 gastos pendientes de liquidar al 50/50 (colegiatura, pediatra, útiles y chamarra), con un saldo a tu favor de $1,850 MXN. Para cerrarlo con tranquilidad:\n\n' +
        '• Verifiquen juntos los tickets guardados en la pantalla de Gastos.\n' +
        '• Usen el botón «Liquidar» para dejar constancia del método elegido.\n' +
        '• Acuerden avisarse por Mensajes antes de gastos extraordinarios.',
      suggestedDraft:
        'Hola Carlos, ya están registrados los comprobantes de noviembre en CoParenting MX (saldo pendiente 50/50 de $1,850 MXN). Cuando tengas oportunidad los revisamos y cerramos la liquidación con calma. ¡Gracias!',
      followUpPrompts: [
        '¿Cómo acordar un cambio de horario sin fricciones?',
        'Recuérdame los horarios del intercambio del lunes',
        'Mensaje breve para compartir la cita dental de Sofía',
      ],
    };
  }

  if (
    n.includes('mensaje') ||
    n.includes('intercambio') ||
    n.includes('redacta') ||
    n.includes('carlos') ||
    n.includes('lunes')
  ) {
    return {
      text:
        'El próximo intercambio es mañana lunes 23 de noviembre a las 6:00 p.m. en la Puerta Norte de la Primaria Benito Juárez. Te preparé un mensaje breve, cálido y claro para confirmar con Carlos:',
      suggestedDraft:
        'Hola Carlos, espero que tengas bonito domingo. Solo para confirmar que mañana lunes salen a las 6:00 p.m. por la Puerta Norte de la escuela. Ya les empaco sus mochilas, tareas revisadas y chamarras para el frío. ¡Gracias!',
      followUpPrompts: [
        'Checklist rápida antes de que Carlos recoja a los niños',
        '¿Cómo cerramos la liquidación de los $1,850 MXN?',
        'Redacta un mensaje amable para confirmar el jueves 26',
      ],
    };
  }

  return {
    text:
      '¡Buena pregunta, Mariana! 🌿 Para mantener el día a día en orden con Sofía y Mateo, suele funcionar mucho:\n\n' +
      '• Mantener los acuerdos breves y por escrito en Mensajes.\n' +
      '• Confirmar horarios y puntos de entrega la noche anterior (como la Puerta Norte mañana a las 6:00 p.m.).\n' +
      '• Registrar los gastos 50/50 con comprobante para liquidar sin pendientes.\n\n' +
      'Si quieres, elige una sugerencia abajo o dime qué mensaje te ayudo a redactar para Carlos.',
    followUpPrompts: [
      'Recuérdame los horarios del intercambio del lunes',
      '¿Cómo cerramos la liquidación de los $1,850 MXN?',
      '¿Qué pendientes escolares tienen Sofía y Mateo esta semana?',
    ],
  };
}

const CARLOS_EXCHANGE_REPLIES = [
  '¡Confirmado, Mariana! Mañana lunes paso puntual a las 6:00 p.m. por la Puerta Norte de la escuela. Ya llevo espacio para las mochilas y las chamarras 🙌',
  'Súper bien, Mariana. Queda anotado: mañana lunes a las 6:00 p.m. en la Puerta Norte de la Primaria Benito Juárez. Ahí estoy puntual por Sofía y Mateo 👍',
];

const CARLOS_EXPENSE_REPLIES = [
  '¡Gracias por avisarme del gasto, Mariana! Ya lo reviso en la sección de Gastos y cuando gustes cerramos la liquidación del saldo de noviembre por transferencia 🌿',
  'Perfecto, Mariana, gracias por subirlo con claridad. Hoy por la tarde reviso el desglose 50/50 en la app y te confirmo la liquidación 👍',
];

const CARLOS_SCHOOL_REPLIES = [
  '¡Anotado! Mañana reviso sus cuadernos y libretas de la escuela con Sofía y Mateo para que lleven sus tareas y avisos al día ✏️',
  'Muchas gracias por el dato escolar, Mariana. Me encargo de apoyar a Sofía y a Mateo con sus tareas y actividades esta semana 🎒',
];

const CARLOS_HEALTH_REPLIES = [
  'Gracias por mantenerme al tanto de su salud, Mariana. Me apunto las fechas para coordinarnos bien con sus citas 🩺',
  '¡Recibido! Qué bueno estar al pendiente de los dos; cualquier cosa de sus citas médicas la revisamos juntos 🌿',
];

const CARLOS_GENERIC_REPLIES = [
  '¡Recibido, Mariana! Gracias por avisarme, así nos coordinamos con toda calma 🙌',
  'Súper bien, quedo pendiente por aquí para lo que necesiten Sofía y Mateo 🌿',
  '¡Gracias por escribirme, Mariana! Que sigan teniendo muy bonito domingo 😊',
];

export function generateCarlosContextualReply(userMessage: string, turnCount: number): string {
  const n = normalizeText(userMessage);

  const mentionsExchange =
    n.includes('intercambio') ||
    n.includes('lunes') ||
    n.includes('recoge') ||
    n.includes('recoger') ||
    n.includes('puerta') ||
    n.includes('6:00') ||
    n.includes('6 pm') ||
    n.includes('hora') ||
    n.includes('mochila') ||
    n.includes('chamarra') ||
    n.includes('manana');

  const mentionsExpense =
    n.includes('gasto') ||
    n.includes('dinero') ||
    n.includes('liquid') ||
    n.includes('saldo') ||
    n.includes('pagar') ||
    n.includes('recibir') ||
    n.includes('50/50') ||
    n.includes('colegiatura') ||
    n.includes('comprobante') ||
    n.includes('ticket') ||
    n.includes('mxn') ||
    n.includes('peso') ||
    n.includes('$');

  const mentionsSchool =
    n.includes('escuela') ||
    n.includes('tarea') ||
    n.includes('maestr') ||
    n.includes('recado') ||
    n.includes('libreta') ||
    n.includes('cuaderno') ||
    n.includes('libro') ||
    n.includes('natacion') ||
    n.includes('clase') ||
    n.includes('uniforme') ||
    n.includes('junta') ||
    n.includes('dibujo') ||
    n.includes('fraccion');

  const mentionsHealth =
    n.includes('salud') ||
    n.includes('doctor') ||
    n.includes('pediatra') ||
    n.includes('dent') ||
    n.includes('vacuna') ||
    n.includes('jarabe') ||
    n.includes('cita');

  // Prioritize explicit expense / school / exchange cues naturally
  if (mentionsExpense) {
    return CARLOS_EXPENSE_REPLIES[turnCount % CARLOS_EXPENSE_REPLIES.length];
  }
  if (mentionsExchange) {
    return CARLOS_EXCHANGE_REPLIES[turnCount % CARLOS_EXCHANGE_REPLIES.length];
  }
  if (mentionsSchool) {
    return CARLOS_SCHOOL_REPLIES[turnCount % CARLOS_SCHOOL_REPLIES.length];
  }
  if (mentionsHealth) {
    return CARLOS_HEALTH_REPLIES[turnCount % CARLOS_HEALTH_REPLIES.length];
  }

  return CARLOS_GENERIC_REPLIES[turnCount % CARLOS_GENERIC_REPLIES.length];
}

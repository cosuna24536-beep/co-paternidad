import type {
  AgendaItem,
  AiChatMessage,
  ChatMessage,
  ChecklistItem,
  ChildHealthRecord,
  ChildProfile,
  ChildSchoolRecord,
  CustodyExchange,
  DiaryEntry,
  Expense,
  FamilyDocument,
  ParentRole,
  TaskItem,
} from '../types';

export const FAMILY_INFO = {
  currentUser: 'Mariana',
  coParent: 'Carlos',
  todayFormatted: 'Domingo 22 de noviembre de 2026',
  todayDayNumber: 22,
  currentMonthLabel: 'Noviembre 2026',
};

export const CHILDREN: Record<'sofia' | 'mateo', ChildProfile> = {
  sofia: {
    id: 'sofia',
    name: 'Sofía',
    age: 9,
    grade: '4.º de primaria',
    school: 'Primaria Benito Juárez',
    avatar: '/src/assets/images/avatar_sofia_1795414024457.jpg',
    emoji: '📚',
    accentBg: '#FFF0EB',
    accentText: '#C94425',
  },
  mateo: {
    id: 'mateo',
    name: 'Mateo',
    age: 6,
    grade: '1.º de primaria',
    school: 'Primaria Benito Juárez',
    avatar: '/src/assets/images/avatar_mateo_1795414025384.jpg',
    emoji: '🎨',
    accentBg: '#EBF2FF',
    accentText: '#1E3A8A',
  },
};

export const INITIAL_EXCHANGE_CHECKLIST: ChecklistItem[] = [
  { id: 'chk-1', label: 'Mochila escolar (Sofía y Mateo)', child: 'todos', checked: true },
  { id: 'chk-2', label: 'Tarea firmada de matemáticas y lectura', child: 'sofia', checked: true },
  { id: 'chk-3', label: 'Chamarra azul marino (tardes frescas)', child: 'mateo', checked: false },
  { id: 'chk-4', label: 'Loncheras y termos con nombre', child: 'todos', checked: false },
];

export const INITIAL_AGENDA: AgendaItem[] = [
  {
    id: 'ag-1',
    time: '09:30 a.m.',
    title: 'Desayuno en familia y lectura',
    detail: 'Sofía eligió empezar su nuevo cuento',
    emoji: '🥞',
    child: 'sofia',
    done: true,
  },
  {
    id: 'ag-2',
    time: '12:00 p.m.',
    title: 'Parque y bici con Mateo',
    detail: 'Llevar casco y botella de agua',
    emoji: '🚲',
    child: 'mateo',
    done: true,
  },
  {
    id: 'ag-3',
    time: '04:30 p.m.',
    title: 'Revisar tareas de la semana',
    detail: 'Fracciones de Sofía y trazos de Mateo',
    emoji: '✏️',
    child: 'todos',
    done: false,
  },
  {
    id: 'ag-4',
    time: '07:00 p.m.',
    title: 'Alistar mochilas para mañana',
    detail: 'Intercambio con Papá a las 6:00 p.m. en la escuela',
    emoji: '🎒',
    child: 'todos',
    done: false,
  },
];

// November 2026 starts on Sunday (day 1 = Sun, day 22 = Sun, day 30 = Mon).
// 17 days Mamá, 13 days Papá.
export const NOVEMBER_2026_CUSTODY: Record<number, ParentRole> = {
  1: 'mama',
  2: 'papa',
  3: 'papa',
  4: 'papa',
  5: 'mama',
  6: 'mama',
  7: 'mama',
  8: 'mama',
  9: 'papa',
  10: 'papa',
  11: 'papa',
  12: 'mama',
  13: 'mama',
  14: 'mama',
  15: 'mama',
  16: 'papa',
  17: 'papa',
  18: 'papa',
  19: 'mama',
  20: 'mama',
  21: 'mama',
  22: 'mama', // Hoy domingo 22
  23: 'papa', // Mañana lunes 23 - Papá recoge a las 6:00 p.m.
  24: 'papa',
  25: 'papa',
  26: 'mama',
  27: 'mama',
  28: 'mama',
  29: 'mama',
  30: 'papa',
};

export const CUSTODY_EXCHANGES: CustodyExchange[] = [
  {
    id: 'ex-1',
    day: 23,
    dateLabel: 'Lunes 23 de noviembre',
    time: '6:00 p.m.',
    location: 'Escuela Primaria Benito Juárez (Puerta Norte)',
    summary: 'Papá recoge a los niños',
    fromParent: 'mama',
    toParent: 'papa',
    itemsToBring: ['Mochila', 'Tarea', 'Chamarra'],
    notes: 'Salen del taller vespertino de lectura y deporte a las 5:50 p.m.',
  },
  {
    id: 'ex-2',
    day: 26,
    dateLabel: 'Jueves 26 de noviembre',
    time: '6:00 p.m.',
    location: 'Casa de Mamá',
    summary: 'Papá entrega a los niños con Mamá',
    fromParent: 'papa',
    toParent: 'mama',
    itemsToBring: ['Mochilas', 'Uniforme de deportes', 'Libreta de avisos'],
    notes: 'Recordar devolver la chamarra azul de Mateo.',
  },
  {
    id: 'ex-3',
    day: 30,
    dateLabel: 'Lunes 30 de noviembre',
    time: '6:00 p.m.',
    location: 'Escuela Primaria Benito Juárez (Puerta Norte)',
    summary: 'Papá recoge a los niños',
    fromParent: 'mama',
    toParent: 'papa',
    itemsToBring: ['Mochila', 'Tarea', 'Chamarra', 'Tenis de natación'],
    notes: 'Sofía tiene práctica el martes por la tarde.',
  },
  {
    id: 'ex-0',
    day: 19,
    dateLabel: 'Jueves 19 de noviembre',
    time: '6:00 p.m.',
    location: 'Casa de Mamá',
    summary: 'Papá entregó a los niños con Mamá',
    fromParent: 'papa',
    toParent: 'mama',
    itemsToBring: ['Mochilas', 'Libro de cuentos de Sofía'],
    notes: 'Intercambio puntual y tranquilo.',
  },
];

// Math verification for initial pending balance ("Por recibir: $1,850 MXN"):
// Sofía pending:
//   Mariana paid $4,200 (Colegiatura) -> Carlos owes $2,100
//   Carlos paid $900 (Útiles) -> Mariana owes $450
//   Net Sofía = +$1,650 MXN por recibir
// Mateo pending:
//   Mariana paid $1,200 (Doctor) -> Carlos owes $600
//   Carlos paid $800 (Ropa) -> Mariana owes $400
//   Net Mateo = +$200 MXN por recibir
// Total Por recibir = $1,650 + $200 = $1,850 MXN
export const INITIAL_EXPENSES: Expense[] = [
  {
    id: 'exp-1',
    concept: 'Colegiatura noviembre',
    category: 'Colegiatura',
    amountMxn: 4200,
    dateLabel: '5 nov 2026',
    paidBy: 'mama',
    child: 'sofia',
    hasReceipt: true,
    receiptNote: 'Comprobante bancario SPEI #44812 — Primaria Benito Juárez',
    status: 'pendiente',
  },
  {
    id: 'exp-2',
    concept: 'Consulta pediatra y jarabe',
    category: 'Doctor',
    amountMxn: 1200,
    dateLabel: '14 nov 2026',
    paidBy: 'mama',
    child: 'mateo',
    hasReceipt: true,
    receiptNote: 'Recibo Dra. Valeria Mendoza + ticket Farmacia Guadalajara',
    status: 'pendiente',
  },
  {
    id: 'exp-3',
    concept: 'Útiles escolares y cuadernos',
    category: 'Útiles',
    amountMxn: 900,
    dateLabel: '11 nov 2026',
    paidBy: 'papa',
    child: 'sofia',
    hasReceipt: true,
    receiptNote: 'Ticket Papelería Lumen — juego de geometría y libros',
    status: 'pendiente',
  },
  {
    id: 'exp-4',
    concept: 'Chamarra escolar de invierno',
    category: 'Ropa',
    amountMxn: 800,
    dateLabel: '18 nov 2026',
    paidBy: 'papa',
    child: 'mateo',
    hasReceipt: true,
    receiptNote: 'Ticket tienda de uniformes — talla 8 azul marino',
    status: 'pendiente',
  },
  {
    id: 'exp-5',
    concept: 'Clases de natación noviembre',
    category: 'Actividades',
    amountMxn: 1100,
    dateLabel: '2 nov 2026',
    paidBy: 'papa',
    child: 'sofia',
    hasReceipt: true,
    receiptNote: 'Recibo Deportivo Lindavista — mensualidad',
    status: 'liquidado',
  },
  {
    id: 'exp-6',
    concept: 'Zapatos escolares negros',
    category: 'Ropa',
    amountMxn: 750,
    dateLabel: '3 nov 2026',
    paidBy: 'mama',
    child: 'mateo',
    hasReceipt: true,
    receiptNote: 'Ticket Zapatería Infantil — talla 18',
    status: 'liquidado',
  },
];

export const INITIAL_MESSAGES: ChatMessage[] = [
  {
    id: 'msg-1',
    sender: 'papa',
    text: '¡Hola Mariana! Qué alegría saber que Sofía terminó su primer libro completo 🎉',
    time: '10:14 a.m.',
    dateGroup: 'Ayer · Sáb 21 nov',
  },
  {
    id: 'msg-2',
    sender: 'mama',
    text: '¡Sí! Estuvo súper emocionada contándome el final. Se lo voy a echar en la mochila por si te lo quiere enseñar.',
    time: '10:18 a.m.',
    dateGroup: 'Ayer · Sáb 21 nov',
  },
  {
    id: 'msg-3',
    sender: 'papa',
    text: 'Me va a encantar escucharlo. Mañana lunes paso puntual a las 6:00 p.m. a la puerta norte de la escuela.',
    time: '10:22 a.m.',
    dateGroup: 'Hoy · Dom 22 nov',
  },
  {
    id: 'msg-4',
    sender: 'mama',
    text: 'Súper bien, Carlos. Les mando sus mochilas, tareas revisadas y las chamarras porque ya refrescó en la tarde.',
    time: '10:25 a.m.',
    dateGroup: 'Hoy · Dom 22 nov',
  },
  {
    id: 'msg-5',
    sender: 'papa',
    text: 'Perfecto, gracias por avisar. También revisé los gastos de noviembre en la app; cuando quieras hacemos la liquidación.',
    time: '10:28 a.m.',
    dateGroup: 'Hoy · Dom 22 nov',
  },
];

export const SUGGESTED_CHAT_REPLIES: string[] = [
  '¡Perfecto, nos vemos mañana a las 6:00 p.m.! 🙌',
  'Ya dejé listas las mochilas y chamarras 🎒',
  'Te aviso si la maestra manda algún recado ✏️',
  'Gracias por estar pendiente, Carlos 🌿',
];

export const INITIAL_AI_MESSAGES: AiChatMessage[] = [
  {
    id: 'ai-1',
    role: 'assistant',
    text: '¡Hola, Mariana! 🌿 Estoy aquí para ayudarte a organizar la semana de Sofía y Mateo, redactar mensajes tranquilos y claros para Carlos o preparar listas de intercambio. ¿En qué te acompaño hoy?',
    time: '10:30 a.m.',
    dateGroup: 'Hoy · Dom 22 nov',
  },
];

export const AI_SUGGESTED_PROMPTS: string[] = [
  '¿Cómo organizo la semana?',
  'Redacta un mensaje amable sobre el intercambio',
  '¿Qué conviene incluir en la mochila de intercambio?',
  'Ideas para llevar los gastos 50/50 con claridad',
];

export const HEALTH_RECORDS: Record<'sofia' | 'mateo', ChildHealthRecord> = {
  sofia: {
    childId: 'sofia',
    weightKg: '29.4 kg',
    heightCm: '134 cm',
    bloodType: 'O+',
    lastCheckup: '15 oct 2026',
    pediatrician: {
      name: 'Dra. Valeria Mendoza Ríos',
      clinic: 'Consultorio Pediátrico Roma Sur',
      phone: '55 4120 8890',
    },
    allergies: ['Polen en primavera (leve)'],
    notes: 'Excelente desarrollo visual y dental. Mantener hidratación en natación.',
    vaccines: [
      { id: 'v-s1', name: 'Influenza estacional 2026', dose: 'Refuerzo anual', date: '18 oct 2026', status: 'Aplicada' },
      { id: 'v-s2', name: 'Triple Viral (SRP)', dose: '2.ª dosis', date: '12 ago 2023', status: 'Aplicada' },
      { id: 'v-s3', name: 'DPT (Refuerzo)', dose: '4 años', date: '04 sep 2021', status: 'Aplicada' },
      { id: 'v-s4', name: 'Revisión dental semestral', dose: 'Preventiva', date: '10 dic 2026', status: 'Próxima' },
    ],
    appointments: [
      {
        id: 'ap-s1',
        title: 'Limpieza dental preventiva',
        doctor: 'Dra. Claudia Herrera (Odontopediatra)',
        date: 'Jueves 10 de diciembre',
        time: '5:00 p.m.',
        location: 'Clínica Sonrisas del Valle',
      },
    ],
  },
  mateo: {
    childId: 'mateo',
    weightKg: '21.2 kg',
    heightCm: '116 cm',
    bloodType: 'O+',
    lastCheckup: '14 nov 2026',
    pediatrician: {
      name: 'Dra. Valeria Mendoza Ríos',
      clinic: 'Consultorio Pediátrico Roma Sur',
      phone: '55 4120 8890',
    },
    allergies: ['Ninguna alergia registrada'],
    notes: 'Tuvo gripa leve el 14 de noviembre; ya terminó jarabe y está completamente recuperado.',
    vaccines: [
      { id: 'v-m1', name: 'Influenza estacional 2026', dose: 'Refuerzo anual', date: '18 oct 2026', status: 'Aplicada' },
      { id: 'v-m2', name: 'Triple Viral (SRP)', dose: '2.ª dosis (6 años)', date: '02 sep 2026', status: 'Aplicada' },
      { id: 'v-m3', name: 'Hexavalente', dose: 'Esquema completo', date: '14 nov 2022', status: 'Aplicada' },
      { id: 'v-m4', name: 'Control niño sano', dose: 'Seguimiento 6 años', date: '16 ene 2027', status: 'Próxima' },
    ],
    appointments: [
      {
        id: 'ap-m1',
        title: 'Control pediátrico de seguimiento',
        doctor: 'Dra. Valeria Mendoza Ríos',
        date: 'Sábado 16 de enero',
        time: '10:30 a.m.',
        location: 'Consultorio Pediátrico Roma Sur',
      },
    ],
  },
};

export const INITIAL_SCHOOL_RECORDS: Record<'sofia' | 'mateo', ChildSchoolRecord> = {
  sofia: {
    childId: 'sofia',
    schoolName: 'Escuela Primaria Benito Juárez',
    grade: '4.º B',
    teacher: 'Mtra. Laura Domínguez',
    scheduleSummary: 'Lunes a viernes · 8:00 a.m. a 2:30 p.m. (taller hasta 5:50 p.m.)',
    weeklyHighlights: [
      { day: 'Lun', activity: 'Taller de lectura · 4:30 p.m.', emoji: '📖' },
      { day: 'Mar', activity: 'Natación · 5:00 p.m.', emoji: '🏊‍♀️' },
      { day: 'Mié', activity: 'Uniforme de deportes', emoji: '👟' },
      { day: 'Vie', activity: 'Entrega de reporte de lectura', emoji: '⭐' },
    ],
    homework: [
      { id: 'hw-s1', subject: 'Matemáticas', title: 'Ejercicios de fracciones (págs. 42–43)', dueDate: 'Lunes 23 nov', done: true },
      { id: 'hw-s2', subject: 'Español', title: 'Dibujo y resumen de su primer libro completo', dueDate: 'Martes 24 nov', done: false },
      { id: 'hw-s3', subject: 'Ciencias Naturales', title: 'Traer 3 hojas secas para herbario', dueDate: 'Jueves 26 nov', done: false },
    ],
    grades: [
      { subject: 'Español', score: 9.8, remark: 'Excelente comprensión lectora' },
      { subject: 'Matemáticas', score: 9.2, remark: 'Muy buen avance en fracciones' },
      { subject: 'Ciencias Naturales', score: 9.5, remark: 'Participativa en experimentos' },
      { subject: 'Educación Artística', score: 10.0, remark: 'Gran creatividad' },
    ],
    notices: [
      {
        id: 'not-s1',
        title: 'Junta informativa del 2.º trimestre',
        date: 'Viernes 4 de diciembre · 8:30 a.m.',
        detail: 'Puede asistir mamá, papá o ambos en el salón 4.º B.',
        emoji: '🗓️',
      },
      {
        id: 'not-s2',
        title: 'Festival de invierno escolar',
        date: 'Miércoles 16 de diciembre · 10:00 a.m.',
        detail: 'Sofía participará en el coro; llevar suéter verde o blanco.',
        emoji: '🎶',
      },
    ],
  },
  mateo: {
    childId: 'mateo',
    schoolName: 'Escuela Primaria Benito Juárez',
    grade: '1.º A',
    teacher: 'Mtro. Ricardo Salgado',
    scheduleSummary: 'Lunes a viernes · 8:00 a.m. a 2:00 p.m. (estancia hasta 5:50 p.m.)',
    weeklyHighlights: [
      { day: 'Lun', activity: 'Taller de arte y dibujo · 4:00 p.m.', emoji: '🎨' },
      { day: 'Mar', activity: 'Educación física (pants escolar)', emoji: '⚽' },
      { day: 'Jue', activity: 'Cuentacuentos en biblioteca', emoji: '🦖' },
      { day: 'Vie', activity: 'Fruta para compartir en recreo', emoji: '🍎' },
    ],
    homework: [
      { id: 'hw-m1', subject: 'Lectoescritura', title: 'Planas de sílabas con M y P', dueDate: 'Lunes 23 nov', done: true },
      { id: 'hw-m2', subject: 'Matemáticas', title: 'Contar del 1 al 50 con dibujos', dueDate: 'Miércoles 25 nov', done: false },
    ],
    grades: [
      { subject: 'Lectoescritura', score: 9.4, remark: 'Ya lee palabras cortas con entusiasmo' },
      { subject: 'Matemáticas', score: 9.6, remark: 'Muy hábil con sumas pequeñas' },
      { subject: 'Conocimiento del Medio', score: 9.5, remark: 'Le encantan los animales y dinosaurios' },
      { subject: 'Educación Física', score: 10.0, remark: 'Mucha energía y trabajo en equipo' },
    ],
    notices: [
      {
        id: 'not-m1',
        title: 'Muestra de dibujos de 1.º A',
        date: 'Jueves 3 de diciembre · 1:15 p.m.',
        detail: 'Mateo expondrá su dibujo de dinosaurio en el patio central.',
        emoji: '🖼️',
      },
    ],
  },
};

export const FAMILY_DOCUMENTS: FamilyDocument[] = [
  {
    id: 'doc-1',
    title: 'Acta de nacimiento — Sofía',
    category: 'Registro Civil',
    child: 'sofia',
    status: 'Guardado',
    updatedAt: 'Copia certificada 2025',
    folio: 'CDMX-2017-048219',
    emoji: '📜',
    summary: 'Documento digitalizado en alta resolución listo para trámites escolares o viajes.',
  },
  {
    id: 'doc-2',
    title: 'Acta de nacimiento — Mateo',
    category: 'Registro Civil',
    child: 'mateo',
    status: 'Guardado',
    updatedAt: 'Copia certificada 2025',
    folio: 'CDMX-2020-091340',
    emoji: '📜',
    summary: 'Copia certificada reciente disponible para ambos padres.',
  },
  {
    id: 'doc-3',
    title: 'CURP certificada — Sofía',
    category: 'Identidad',
    child: 'sofia',
    status: 'Guardado',
    updatedAt: 'Verificada oct 2026',
    folio: 'CURP verificada RENAPO',
    emoji: '🪪',
    summary: 'Constancia actualizada en formato PDF para inscripciones y actividades.',
  },
  {
    id: 'doc-4',
    title: 'CURP certificada — Mateo',
    category: 'Identidad',
    child: 'mateo',
    status: 'Guardado',
    updatedAt: 'Verificada oct 2026',
    folio: 'CURP verificada RENAPO',
    emoji: '🪪',
    summary: 'Constancia actualizada en formato PDF lista para compartir.',
  },
  {
    id: 'doc-5',
    title: 'Cartilla Nacional de Vacunación — Sofía',
    category: 'Salud',
    child: 'sofia',
    status: 'Guardado',
    updatedAt: 'Actualizada 18 oct 2026',
    folio: 'Esquema al día (Influenza 2026)',
    emoji: '💉',
    summary: 'Páginas escaneadas con sello de vacuna de influenza de octubre 2026.',
  },
  {
    id: 'doc-6',
    title: 'Cartilla Nacional de Vacunación — Mateo',
    category: 'Salud',
    child: 'mateo',
    status: 'Guardado',
    updatedAt: 'Actualizada 18 oct 2026',
    folio: 'Esquema al día (SRP + Influenza)',
    emoji: '💉',
    summary: 'Incluye refuerzo de 6 años aplicado en septiembre 2026.',
  },
  {
    id: 'doc-7',
    title: 'Credenciales escolares 2026–2027',
    category: 'Escuela',
    child: 'todos',
    status: 'Guardado',
    updatedAt: 'Ciclo escolar vigente',
    folio: 'Primaria Benito Juárez',
    emoji: '🏫',
    summary: 'Credenciales de autorización para recoger a Sofía y Mateo (Mamá y Papá).',
  },
];

export const INITIAL_TASKS: TaskItem[] = [
  {
    id: 't-1',
    title: 'Empacar mochila, tarea y chamarra para el lunes',
    category: 'Intercambio',
    child: 'todos',
    dueLabel: 'Hoy por la noche',
    done: false,
    emoji: '🎒',
  },
  {
    id: 't-2',
    title: 'Forrar cuaderno nuevo de Ciencias de Sofía',
    category: 'Escuela',
    child: 'sofia',
    dueLabel: 'Lunes 23 nov',
    done: false,
    emoji: '📘',
  },
  {
    id: 't-3',
    title: 'Marcar chamarra escolar de Mateo con su nombre',
    category: 'Hogar',
    child: 'mateo',
    dueLabel: 'Hoy',
    done: true,
    emoji: '🧥',
  },
  {
    id: 't-4',
    title: 'Confirmar cita dental de Sofía con Carlos',
    category: 'Salud',
    child: 'sofia',
    dueLabel: 'Esta semana',
    done: false,
    emoji: '🦷',
  },
  {
    id: 't-5',
    title: 'Comprar fruta para la semana y loncheras',
    category: 'Hogar',
    child: 'todos',
    dueLabel: 'Hoy',
    done: true,
    emoji: '🍓',
  },
];

export const INITIAL_DIARY_ENTRIES: DiaryEntry[] = [
  {
    id: 'dia-1',
    childId: 'sofia',
    title: '¡Sofía leyó su primer libro completo!',
    dateLabel: 'Domingo 22 de noviembre · Hoy',
    author: 'Mariana',
    story:
      'Terminó las 96 páginas de "El bosque de las luciérnagas" sin saltarse ni un capítulo. Nos contó el final con una sonrisa enorme mientras tomábamos chocolate calientito.',
    emoji: '🎉',
    image: '/src/assets/images/diary_sofia_book_1795414024356.jpg',
    isCelebration: true,
    likes: 2,
    likedByMe: true,
  },
  {
    id: 'dia-2',
    childId: 'mateo',
    title: 'El dinosaurio sonriente de Mateo',
    dateLabel: 'Viernes 20 de noviembre',
    author: 'Mariana',
    story:
      'Hizo su dibujo para la exposición de 1.º A y lo tituló "Dino feliz bajo el sol". Pidió que le tomáramos foto para mandársela a su papá.',
    emoji: '🦕',
    image: '/src/assets/images/diary_mateo_art_1795414022299.jpg',
    likes: 2,
    likedByMe: false,
  },
  {
    id: 'dia-3',
    childId: 'mateo',
    title: '¡Ya anda en bici sin rueditas!',
    dateLabel: 'Domingo 15 de noviembre',
    author: 'Carlos',
    story:
      'En el parque dio tres vueltas completas solito y gritaba "¡mira papá, ya vuelo!". Estaba súper orgulloso de sí mismo.',
    emoji: '🚲',
    likes: 2,
    likedByMe: true,
  },
  {
    id: 'dia-4',
    childId: 'sofia',
    title: 'Primera medalla de participación en natación',
    dateLabel: 'Sábado 7 de noviembre',
    author: 'Carlos',
    story:
      'Nadó 25 metros estilo crol sin parar. Al salir corrió a abrazarnos y preguntó cuándo toca la siguiente clase.',
    emoji: '🏅',
    likes: 2,
    likedByMe: true,
  },
];

export function formatMxn(amount: number): string {
  return `$${Math.abs(Math.round(amount)).toLocaleString('es-MX')} MXN`;
}

export function computeBalance(expenses: Expense[], filter: 'todos' | 'sofia' | 'mateo' = 'todos') {
  const pending = expenses.filter(
    (e) => e.status === 'pendiente' && (filter === 'todos' || e.child === filter || e.child === 'todos')
  );
  let mamaPaid = 0;
  let papaPaid = 0;

  for (const exp of pending) {
    // If filtering by one child and expense is shared ('todos'), count half of the expense for that child
    const weight = filter !== 'todos' && exp.child === 'todos' ? 0.5 : 1;
    const weightedAmount = exp.amountMxn * weight;
    if (exp.paidBy === 'mama') {
      mamaPaid += weightedAmount;
    } else {
      papaPaid += weightedAmount;
    }
  }

  // Positive => Mariana receives from Carlos ("Por recibir")
  // Negative => Mariana owes Carlos ("Por pagar")
  const netForMama = (mamaPaid - papaPaid) / 2;
  return {
    mamaPaid,
    papaPaid,
    totalPending: mamaPaid + papaPaid,
    netForMama,
    pendingCount: pending.length,
  };
}

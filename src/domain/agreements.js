export const AGREEMENT_STATUS = {
  PENDING: 'pending',
  ACCEPTED: 'accepted',
  DECLINED: 'declined',
  COUNTERED: 'countered'
};

export const AGREEMENT_TYPES = {
  SCHEDULE_CHANGE: 'schedule_change',
  EXPENSE_REVIEW: 'expense_review',
  DOCUMENT_REQUEST: 'document_request'
};

export const INITIAL_AGREEMENTS = [
  {
    id: 1,
    childId: 1,
    type: AGREEMENT_TYPES.SCHEDULE_CHANGE,
    title: 'Cambio de horario para clase de piano',
    requestedBy: 'Papa',
    requestedTo: 'Mama',
    dueDate: '2026-05-29',
    status: AGREEMENT_STATUS.PENDING,
    summary: 'Solicita mover la clase del viernes 16:00 al sabado 11:00.',
    auditTrail: ['Papa creo la solicitud', 'Pendiente de respuesta de Mama']
  },
  {
    id: 2,
    childId: 1,
    type: AGREEMENT_TYPES.EXPENSE_REVIEW,
    title: 'Revision de gasto de uniformes',
    requestedBy: 'Mama',
    requestedTo: 'Papa',
    dueDate: '2026-05-31',
    status: AGREEMENT_STATUS.PENDING,
    summary: 'Solicita confirmar el gasto de uniformes por $450 MXN.',
    auditTrail: ['Mama adjunto recibo', 'Pendiente de confirmacion']
  },
  {
    id: 3,
    childId: 1,
    type: AGREEMENT_TYPES.DOCUMENT_REQUEST,
    title: 'Documento para viaje escolar',
    requestedBy: 'Mama',
    requestedTo: 'Papa',
    dueDate: '2026-06-03',
    status: AGREEMENT_STATUS.COUNTERED,
    summary: 'Se pidio copia de identificacion para completar autorizacion escolar.',
    auditTrail: ['Mama solicito documento', 'Papa propuso entregarlo el lunes']
  }
];

export function getAgreementTypeLabel(type) {
  const labels = {
    [AGREEMENT_TYPES.SCHEDULE_CHANGE]: 'Horario',
    [AGREEMENT_TYPES.EXPENSE_REVIEW]: 'Gasto',
    [AGREEMENT_TYPES.DOCUMENT_REQUEST]: 'Documento'
  };

  return labels[type] ?? 'Acuerdo';
}

export function getAgreementStatusLabel(status) {
  const labels = {
    [AGREEMENT_STATUS.PENDING]: 'Pendiente',
    [AGREEMENT_STATUS.ACCEPTED]: 'Aceptado',
    [AGREEMENT_STATUS.DECLINED]: 'Rechazado',
    [AGREEMENT_STATUS.COUNTERED]: 'Contrapropuesta'
  };

  return labels[status] ?? 'Pendiente';
}

export function getAgreementStatusClasses(status) {
  const classes = {
    [AGREEMENT_STATUS.PENDING]: 'bg-amber-50 text-amber-800 border-amber-200',
    [AGREEMENT_STATUS.ACCEPTED]: 'bg-emerald-50 text-emerald-800 border-emerald-200',
    [AGREEMENT_STATUS.DECLINED]: 'bg-rose-50 text-rose-800 border-rose-200',
    [AGREEMENT_STATUS.COUNTERED]: 'bg-blue-50 text-blue-800 border-blue-200'
  };

  return classes[status] ?? classes[AGREEMENT_STATUS.PENDING];
}

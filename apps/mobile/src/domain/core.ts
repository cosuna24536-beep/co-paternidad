export const EVENT_STATUS = {
  CONFIRMED: 'confirmed',
  PLANNING: 'planning',
  CANCELED: 'canceled'
} as const;

export const EXPENSE_STATUS = {
  PENDING: 'pending',
  SETTLED: 'settled',
  DISPUTED: 'disputed'
} as const;

export const AGREEMENT_STATUS = {
  PENDING: 'pending',
  ACCEPTED: 'accepted',
  COUNTERED: 'countered',
  DECLINED: 'declined'
} as const;

export type FamilyEvent = {
  id: string;
  childId: string;
  title: string;
  date: string;
  time: string | null;
  location: string | null;
  status: (typeof EVENT_STATUS)[keyof typeof EVENT_STATUS];
  createdByUserId: string;
};

export type FamilyExpense = {
  id: string;
  childId: string;
  description: string;
  amountMXN: number;
  paidByUserId: string;
  status: (typeof EXPENSE_STATUS)[keyof typeof EXPENSE_STATUS];
};

export type AgreementRequest = {
  id: string;
  childId: string;
  type: 'schedule_change' | 'expense_review' | 'document_request';
  title: string;
  description: string;
  createdByUserId: string;
  assignedToUserId: string;
  status: (typeof AGREEMENT_STATUS)[keyof typeof AGREEMENT_STATUS];
};

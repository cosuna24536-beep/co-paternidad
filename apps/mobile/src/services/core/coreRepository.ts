import {
  type AgreementRequest,
  type FamilyEvent,
  type FamilyExpense
} from '../../domain/core';
import { apiRequest, subscribeWithPolling } from '../api/client';

export type CreateEventInput = {
  familyId: string;
  childId: string;
  title: string;
  date: string;
  time?: string;
  location?: string;
};

export type CreateExpenseInput = {
  familyId: string;
  childId: string;
  description: string;
  amountMXN: number;
};

export type CreateAgreementInput = {
  familyId: string;
  childId: string;
  assignedToUserId: string;
  title: string;
  description: string;
  type: 'schedule_change' | 'expense_review' | 'document_request';
};

export type AgreementResponseStatus = 'accepted' | 'countered' | 'declined';

export type RespondToAgreementInput = {
  familyId: string;
  agreementId: string;
  status: AgreementResponseStatus;
};

export async function createFamilyEvent(input: CreateEventInput) {
  const result = await apiRequest<{ eventId: string }>(`/families/${input.familyId}/events`, {
    body: JSON.stringify({
      childId: input.childId,
      date: input.date,
      location: input.location?.trim() || undefined,
      time: input.time?.trim() || undefined,
      title: input.title.trim()
    }),
    method: 'POST'
  });

  return result.eventId;
}

export async function createFamilyExpense(input: CreateExpenseInput) {
  const result = await apiRequest<{ expenseId: string }>(`/families/${input.familyId}/expenses`, {
    body: JSON.stringify({
      amountMXN: input.amountMXN,
      childId: input.childId,
      description: input.description.trim()
    }),
    method: 'POST'
  });

  return result.expenseId;
}

export async function createAgreementRequest(input: CreateAgreementInput) {
  const result = await apiRequest<{ agreementId: string }>(`/families/${input.familyId}/agreements`, {
    body: JSON.stringify({
      assignedToUserId: input.assignedToUserId,
      childId: input.childId,
      description: input.description.trim(),
      title: input.title.trim(),
      type: input.type
    }),
    method: 'POST'
  });

  return result.agreementId;
}

export function subscribeFamilyCollection(
  familyId: string,
  collectionName: 'events' | 'expenses' | 'agreement_requests',
  onChange: (items: Array<Record<string, unknown>>) => void,
  onError: (error: Error) => void
) {
  return subscribeWithPolling(async () => {
    const result = await apiRequest<{ items: Array<Record<string, unknown>> }>(
      `/families/${familyId}/core/${collectionName}`
    );
    onChange(result.items);
  }, onError);
}

export function subscribeFamilyEvents(
  familyId: string,
  onChange: (items: FamilyEvent[]) => void,
  onError: (error: Error) => void
) {
  return subscribeCoreCollection<FamilyEvent>(familyId, 'events', onChange, onError);
}

export function subscribeFamilyExpenses(
  familyId: string,
  onChange: (items: FamilyExpense[]) => void,
  onError: (error: Error) => void
) {
  return subscribeCoreCollection<FamilyExpense>(familyId, 'expenses', onChange, onError);
}

export function subscribeAgreementRequests(
  familyId: string,
  onChange: (items: AgreementRequest[]) => void,
  onError: (error: Error) => void
) {
  return subscribeCoreCollection<AgreementRequest>(familyId, 'agreement_requests', onChange, onError);
}

export async function respondToAgreementRequest(input: RespondToAgreementInput) {
  await apiRequest(`/families/${input.familyId}/agreements/${input.agreementId}/respond`, {
    body: JSON.stringify({ status: input.status }),
    method: 'POST'
  });
}

function subscribeCoreCollection<T>(
  familyId: string,
  collectionName: 'events' | 'expenses' | 'agreement_requests',
  onChange: (items: T[]) => void,
  onError: (error: Error) => void
) {
  return subscribeWithPolling(async () => {
    const result = await apiRequest<{ items: T[] }>(
      `/families/${familyId}/core/${collectionName}`
    );
    onChange(result.items);
  }, onError);
}

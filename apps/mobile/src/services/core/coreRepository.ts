import {
  collection,
  onSnapshot,
  orderBy,
  query,
  type DocumentData,
  type QueryDocumentSnapshot
} from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';

import {
  AGREEMENT_STATUS,
  EVENT_STATUS,
  EXPENSE_STATUS,
  type FamilyEvent,
  type FamilyExpense,
  type AgreementRequest
} from '../../domain/core';
import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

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

export type AgreementResponseStatus =
  | typeof AGREEMENT_STATUS.ACCEPTED
  | typeof AGREEMENT_STATUS.COUNTERED
  | typeof AGREEMENT_STATUS.DECLINED;

export type RespondToAgreementInput = {
  familyId: string;
  agreementId: string;
  status: AgreementResponseStatus;
};

function requireServices() {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  return services;
}

function requireDb() {
  return requireServices().db;
}

export async function createFamilyEvent(input: CreateEventInput) {
  const services = requireServices();
  const callable = httpsCallable<CreateEventInput, { eventId: string }>(
    services.functions,
    'createFamilyEvent'
  );
  const result = await callable({
    ...input,
    location: input.location?.trim() || undefined,
    title: input.title.trim()
  });

  return result.data.eventId;
}

export async function createFamilyExpense(input: CreateExpenseInput) {
  const services = requireServices();
  const callable = httpsCallable<CreateExpenseInput, { expenseId: string }>(
    services.functions,
    'createFamilyExpense'
  );
  const result = await callable({
    ...input,
    description: input.description.trim()
  });

  return result.data.expenseId;
}

export async function createAgreementRequest(input: CreateAgreementInput) {
  const services = requireServices();
  const callable = httpsCallable<CreateAgreementInput, { agreementId: string }>(
    services.functions,
    'createAgreementRequest'
  );
  const result = await callable({
    ...input,
    description: input.description.trim(),
    title: input.title.trim()
  });

  return result.data.agreementId;
}

export function subscribeFamilyCollection(
  familyId: string,
  collectionName: 'events' | 'expenses' | 'agreement_requests',
  onChange: (items: Array<Record<string, unknown>>) => void,
  onError: (error: Error) => void
) {
  const db = requireDb();
  const ref = collection(db, 'families', familyId, collectionName);
  const orderedQuery = query(ref, orderBy('createdAt', 'desc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map(snapshotToObject));
    },
    onError
  );
}

export function subscribeFamilyEvents(
  familyId: string,
  onChange: (items: FamilyEvent[]) => void,
  onError: (error: Error) => void
) {
  const db = requireDb();
  const ref = collection(db, 'families', familyId, 'events');
  const orderedQuery = query(ref, orderBy('createdAt', 'desc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map(snapshotToFamilyEvent));
    },
    onError
  );
}

export function subscribeFamilyExpenses(
  familyId: string,
  onChange: (items: FamilyExpense[]) => void,
  onError: (error: Error) => void
) {
  const db = requireDb();
  const ref = collection(db, 'families', familyId, 'expenses');
  const orderedQuery = query(ref, orderBy('createdAt', 'desc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map(snapshotToFamilyExpense));
    },
    onError
  );
}

export function subscribeAgreementRequests(
  familyId: string,
  onChange: (items: AgreementRequest[]) => void,
  onError: (error: Error) => void
) {
  const db = requireDb();
  const ref = collection(db, 'families', familyId, 'agreement_requests');
  const orderedQuery = query(ref, orderBy('createdAt', 'desc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map(snapshotToAgreementRequest));
    },
    onError
  );
}

export async function respondToAgreementRequest(input: RespondToAgreementInput) {
  const services = requireServices();
  const callable = httpsCallable<
    RespondToAgreementInput,
    { agreementId: string; status: AgreementResponseStatus }
  >(
    services.functions,
    'respondToAgreementRequest'
  );
  await callable(input);
}

function snapshotToObject(snapshot: QueryDocumentSnapshot<DocumentData>) {
  return {
    id: snapshot.id,
    ...snapshot.data()
  };
}

function snapshotToFamilyEvent(
  snapshot: QueryDocumentSnapshot<DocumentData>
): FamilyEvent {
  const data = snapshot.data();

  return {
    id: snapshot.id,
    childId: readString(data.childId) ?? '',
    title: readString(data.title) ?? 'Evento sin titulo',
    date: readString(data.date) ?? '',
    time: readOptionalString(data.time),
    location: readOptionalString(data.location),
    status: readEventStatus(data.status),
    createdByUserId: readString(data.createdByUserId) ?? ''
  };
}

function snapshotToFamilyExpense(
  snapshot: QueryDocumentSnapshot<DocumentData>
): FamilyExpense {
  const data = snapshot.data();

  return {
    id: snapshot.id,
    childId: readString(data.childId) ?? '',
    description: readString(data.description) ?? 'Gasto sin descripcion',
    amountMXN: readMoneyAmount(data.amountMXN),
    paidByUserId: readString(data.paidByUserId) ?? '',
    status: readExpenseStatus(data.status)
  };
}

function snapshotToAgreementRequest(
  snapshot: QueryDocumentSnapshot<DocumentData>
): AgreementRequest {
  const data = snapshot.data();

  return {
    id: snapshot.id,
    childId: readString(data.childId) ?? '',
    type: readAgreementType(data.type),
    title: readString(data.title) ?? 'Solicitud sin titulo',
    description: readString(data.description) ?? '',
    createdByUserId: readString(data.createdByUserId) ?? '',
    assignedToUserId: readString(data.assignedToUserId) ?? '',
    status: readAgreementStatus(data.status)
  };
}

function readString(value: unknown) {
  return typeof value === 'string' && value.trim() ? value : null;
}

function readOptionalString(value: unknown) {
  return typeof value === 'string' && value.trim() ? value : null;
}

function readMoneyAmount(value: unknown) {
  return typeof value === 'number' && Number.isFinite(value) ? value : 0;
}

function readEventStatus(value: unknown): FamilyEvent['status'] {
  return Object.values(EVENT_STATUS).includes(value as FamilyEvent['status'])
    ? (value as FamilyEvent['status'])
    : EVENT_STATUS.CONFIRMED;
}

function readExpenseStatus(value: unknown): FamilyExpense['status'] {
  return Object.values(EXPENSE_STATUS).includes(value as FamilyExpense['status'])
    ? (value as FamilyExpense['status'])
    : EXPENSE_STATUS.PENDING;
}

function readAgreementType(value: unknown): AgreementRequest['type'] {
  return ['schedule_change', 'expense_review', 'document_request'].includes(
    value as AgreementRequest['type']
  )
    ? (value as AgreementRequest['type'])
    : 'document_request';
}

function readAgreementStatus(value: unknown): AgreementRequest['status'] {
  return Object.values(AGREEMENT_STATUS).includes(value as AgreementRequest['status'])
    ? (value as AgreementRequest['status'])
    : AGREEMENT_STATUS.PENDING;
}

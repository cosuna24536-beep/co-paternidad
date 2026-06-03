import {
  collection,
  onSnapshot,
  orderBy,
  query,
  type DocumentData,
  type Firestore,
  type QueryDocumentSnapshot
} from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';

import {
  FAMILY_ROLES,
  type ChildProfile,
  type FamilyMember,
  type FamilyRole
} from '../../domain/family';
import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

export type CreateFamilyInput = {
  displayName: string;
  familyName: string;
  childName?: string;
};

export type CreateFamilyResult = {
  familyId: string;
  childId: string | null;
};

export type JoinFamilyInput = {
  displayName: string;
  inviteCode: string;
};

export type CreateChildProfileInput = {
  familyId: string;
  displayName: string;
  birthDate?: string | null;
};

export type UpdateFamilyMemberRoleInput = {
  familyId: string;
  memberUserId: string;
  role: Exclude<FamilyRole, 'payer'>;
};

export type DeactivateFamilyMemberInput = {
  familyId: string;
  memberUserId: string;
};

type CreateChildProfileResult = {
  childId: string;
};

type UpdateFamilyMemberRoleResult = {
  memberUserId: string;
  role: Exclude<FamilyRole, 'payer'>;
};

type DeactivateFamilyMemberResult = {
  memberUserId: string;
  isActive: false;
};

function requireServices() {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  return services;
}

function requireFirestore(): Firestore {
  const services = requireServices();

  return services.db;
}

export async function createFamily(input: CreateFamilyInput): Promise<CreateFamilyResult> {
  const services = requireServices();
  const callable = httpsCallable<
    { displayName: string; familyName: string; childName?: string },
    CreateFamilyResult
  >(services.functions, 'createFamilySpace');
  const result = await callable({
    displayName: input.displayName,
    familyName: input.familyName,
    childName: input.childName
  });

  return result.data;
}

export async function createInviteCode(familyId: string) {
  const services = requireServices();

  const callable = httpsCallable<
    { familyId: string },
    { code: string; expiresAt: number }
  >(services.functions, 'createInviteCode');
  const result = await callable({ familyId });

  return result.data.code;
}

export async function joinFamilyWithInviteCode(input: JoinFamilyInput) {
  const services = requireServices();

  const callable = httpsCallable<
    { displayName: string; inviteCode: string },
    { familyId: string }
  >(services.functions, 'acceptInviteCode');
  const result = await callable({
    displayName: input.displayName,
    inviteCode: input.inviteCode
  });

  return result.data.familyId;
}

export async function createChildProfile(input: CreateChildProfileInput) {
  const displayName = input.displayName.trim();

  if (!displayName) {
    throw new Error('Child display name is required.');
  }

  const services = requireServices();
  const callable = httpsCallable<
    CreateChildProfileInput,
    CreateChildProfileResult
  >(services.functions, 'createChildProfile');
  const result = await callable({
    familyId: input.familyId,
    displayName,
    birthDate: input.birthDate ?? null
  });

  return result.data.childId;
}

export async function updateFamilyMemberRole(input: UpdateFamilyMemberRoleInput) {
  const services = requireServices();
  const callable = httpsCallable<
    UpdateFamilyMemberRoleInput,
    UpdateFamilyMemberRoleResult
  >(services.functions, 'updateFamilyMemberRole');
  const result = await callable(input);

  return result.data;
}

export async function deactivateFamilyMember(input: DeactivateFamilyMemberInput) {
  const services = requireServices();
  const callable = httpsCallable<
    DeactivateFamilyMemberInput,
    DeactivateFamilyMemberResult
  >(services.functions, 'deactivateFamilyMember');
  const result = await callable(input);

  return result.data;
}

export function subscribeChildProfiles(
  familyId: string,
  onChange: (children: ChildProfile[]) => void,
  onError: (error: Error) => void
) {
  const db = requireFirestore();
  const ref = collection(db, 'families', familyId, 'children');
  const orderedQuery = query(ref, orderBy('createdAt', 'asc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map((docSnapshot) => mapChildProfile(familyId, docSnapshot)));
    },
    onError
  );
}

export function subscribeFamilyMembers(
  familyId: string,
  onChange: (members: FamilyMember[]) => void,
  onError: (error: Error) => void
) {
  const db = requireFirestore();
  const ref = collection(db, 'families', familyId, 'members');
  const orderedQuery = query(ref, orderBy('joinedAt', 'asc'));

  return onSnapshot(
    orderedQuery,
    (snapshot) => {
      onChange(snapshot.docs.map((docSnapshot) => mapFamilyMember(familyId, docSnapshot)));
    },
    onError
  );
}

function mapChildProfile(
  familyId: string,
  snapshot: QueryDocumentSnapshot<DocumentData>
): ChildProfile {
  const data = snapshot.data();
  const displayName = readString(data.displayName) ?? 'Perfil sin nombre';

  return {
    id: snapshot.id,
    familyId,
    displayName,
    birthDate: readString(data.birthDate),
    avatarLabel: readString(data.avatarLabel) ?? displayName.slice(0, 1).toUpperCase(),
    isActive: data.isActive === true
  };
}

function mapFamilyMember(
  familyId: string,
  snapshot: QueryDocumentSnapshot<DocumentData>
): FamilyMember {
  const data = snapshot.data();

  return {
    id: snapshot.id,
    familyId,
    userId: snapshot.id,
    role: readRole(data.role),
    displayName: readString(data.displayName) ?? 'Adulto autorizado',
    invitedByUserId: readString(data.invitedByUserId),
    joinedAt: readDate(data.joinedAt),
    isActive: data.isActive === true
  };
}

function readString(value: unknown) {
  return typeof value === 'string' && value.trim() ? value : null;
}

function readRole(value: unknown): FamilyRole {
  return Object.values(FAMILY_ROLES).includes(value as FamilyRole)
    ? (value as FamilyRole)
    : FAMILY_ROLES.VIEWER;
}

function readDate(value: unknown) {
  if (!value) {
    return null;
  }

  if (typeof value === 'string') {
    return value;
  }

  if (
    typeof value === 'object' &&
    'toDate' in value &&
    typeof value.toDate === 'function'
  ) {
    return value.toDate().toISOString();
  }

  return null;
}

import {
  FAMILY_ROLES,
  type ChildProfile,
  type FamilyMember,
  type FamilyRole
} from '../../domain/family';
import { apiRequest, subscribeWithPolling } from '../api/client';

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

type FamilySnapshot = {
  children: ChildProfile[];
  members: FamilyMember[];
};

export async function createFamily(input: CreateFamilyInput): Promise<CreateFamilyResult> {
  return apiRequest<CreateFamilyResult>('/families', {
    body: JSON.stringify({
      displayName: input.displayName,
      familyName: input.familyName,
      childName: input.childName
    }),
    method: 'POST'
  });
}

export async function createInviteCode(familyId: string) {
  const result = await apiRequest<{ code: string }>(`/families/${familyId}/invites`, {
    method: 'POST'
  });

  return result.code;
}

export async function joinFamilyWithInviteCode(input: JoinFamilyInput) {
  const result = await apiRequest<{ familyId: string }>('/families/join', {
    body: JSON.stringify(input),
    method: 'POST'
  });

  return result.familyId;
}

export async function createChildProfile(input: CreateChildProfileInput) {
  const result = await apiRequest<{ childId: string }>(`/families/${input.familyId}/children`, {
    body: JSON.stringify({
      birthDate: input.birthDate ?? null,
      displayName: input.displayName.trim()
    }),
    method: 'POST'
  });

  return result.childId;
}

export async function updateFamilyMemberRole(input: UpdateFamilyMemberRoleInput) {
  const result = await apiRequest<{
    memberUserId: string;
    role: Exclude<FamilyRole, 'payer'>;
  }>(`/families/${input.familyId}/members/${input.memberUserId}/role`, {
    body: JSON.stringify({ role: input.role }),
    method: 'PATCH'
  });

  return result;
}

export async function deactivateFamilyMember(input: DeactivateFamilyMemberInput) {
  const result = await apiRequest<{
    memberUserId: string;
    isActive: false;
  }>(`/families/${input.familyId}/members/${input.memberUserId}`, {
    method: 'DELETE'
  });

  return result;
}

export function subscribeChildProfiles(
  familyId: string,
  onChange: (children: ChildProfile[]) => void,
  onError: (error: Error) => void
) {
  return subscribeWithPolling(async () => {
    const snapshot = await apiRequest<FamilySnapshot>(`/families/${familyId}`);
    onChange(snapshot.children.map(mapChildProfile));
  }, onError);
}

export function subscribeFamilyMembers(
  familyId: string,
  onChange: (members: FamilyMember[]) => void,
  onError: (error: Error) => void
) {
  return subscribeWithPolling(async () => {
    const snapshot = await apiRequest<FamilySnapshot>(`/families/${familyId}`);
    onChange(snapshot.members.map((member) => mapFamilyMember(familyId, member)));
  }, onError);
}

function mapChildProfile(child: ChildProfile): ChildProfile {
  return {
    ...child,
    avatarLabel: child.avatarLabel || child.displayName.slice(0, 1).toUpperCase(),
    birthDate: child.birthDate ?? null,
    isActive: child.isActive !== false
  };
}

function mapFamilyMember(familyId: string, member: FamilyMember): FamilyMember {
  return {
    ...member,
    familyId,
    role: Object.values(FAMILY_ROLES).includes(member.role) ? member.role : FAMILY_ROLES.VIEWER
  };
}

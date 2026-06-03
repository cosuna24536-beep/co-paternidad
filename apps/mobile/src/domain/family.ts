export const FAMILY_ROLES = {
  PAYER: 'payer',
  CO_PARENT: 'coParent',
  GUARDIAN: 'guardian',
  VIEWER: 'viewer'
} as const;

export type FamilyRole = (typeof FAMILY_ROLES)[keyof typeof FAMILY_ROLES];

export type FamilyMember = {
  id: string;
  familyId: string;
  userId: string;
  role: FamilyRole;
  displayName: string;
  invitedByUserId: string | null;
  joinedAt: string | null;
  isActive: boolean;
};

export type ChildProfile = {
  id: string;
  familyId: string;
  displayName: string;
  birthDate: string | null;
  avatarLabel: string;
  isActive: boolean;
};

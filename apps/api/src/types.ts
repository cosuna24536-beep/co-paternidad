export type FamilyRole = 'payer' | 'coParent' | 'guardian' | 'viewer';

export type AuthUser = {
  displayName: string;
  email: string;
  id: string;
  photoUrl?: string | null;
  avatarId?: string | null;
};

export type AuthedRequest = {
  user: AuthUser;
};


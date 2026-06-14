export type FamilyRole = 'payer' | 'coParent' | 'guardian' | 'viewer';

export type AuthUser = {
  displayName: string;
  email: string;
  id: string;
};

export type AuthedRequest = {
  user: AuthUser;
};


import { apiRequest } from '../api/client';

export type PrivacyRequestType = 'account_deletion' | 'data_export';
export type PrivacyRequestStatus = 'pending' | 'in_review' | 'completed' | 'rejected';

export type PrivacyRequestResult = {
  requestId: string;
  status: PrivacyRequestStatus;
  type: PrivacyRequestType;
};

export type PrivacyRequestsResult = {
  requests: PrivacyRequestResult[];
};

type PrivacyRequestInput = {
  activeFamilyId?: string | null;
};

export async function requestAccountDeletion(
  input: PrivacyRequestInput
): Promise<PrivacyRequestResult> {
  return apiRequest<PrivacyRequestResult>('/privacy/account-deletion', {
    body: JSON.stringify({ activeFamilyId: input.activeFamilyId ?? null }),
    method: 'POST'
  });
}

export async function requestDataExport(
  input: PrivacyRequestInput
): Promise<PrivacyRequestResult> {
  return apiRequest<PrivacyRequestResult>('/privacy/data-export', {
    body: JSON.stringify({ activeFamilyId: input.activeFamilyId ?? null }),
    method: 'POST'
  });
}

export async function getMyPrivacyRequests(): Promise<PrivacyRequestsResult> {
  return apiRequest<PrivacyRequestsResult>('/privacy/requests');
}

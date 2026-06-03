import { httpsCallable } from 'firebase/functions';

import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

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
  return callPrivacyFunction('requestAccountDeletion', input);
}

export async function requestDataExport(
  input: PrivacyRequestInput
): Promise<PrivacyRequestResult> {
  return callPrivacyFunction('requestDataExport', input);
}

export async function getMyPrivacyRequests(): Promise<PrivacyRequestsResult> {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  const callable = httpsCallable<void, PrivacyRequestsResult>(
    services.functions,
    'getMyPrivacyRequests'
  );
  const result = await callable();

  return {
    requests: Array.isArray(result.data.requests) ? result.data.requests : []
  };
}

async function callPrivacyFunction(
  functionName: 'requestAccountDeletion' | 'requestDataExport',
  input: PrivacyRequestInput
) {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  const callable = httpsCallable<PrivacyRequestInput, PrivacyRequestResult>(
    services.functions,
    functionName
  );
  const result = await callable({
    activeFamilyId: input.activeFamilyId ?? null
  });

  return result.data;
}

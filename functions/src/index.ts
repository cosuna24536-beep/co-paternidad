import { randomBytes } from 'node:crypto';

import { initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { HttpsError, onCall, onRequest } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';

import {
  normalizeEntitlements,
  normalizePlanId,
  normalizeSubscriptionStatus
} from './billingNormalization';

initializeApp();

const db = getFirestore();
const revenueCatWebhookAuthHeader = defineSecret('REVENUECAT_WEBHOOK_AUTH_HEADER');

type FamilyRole = 'payer' | 'coParent' | 'guardian' | 'viewer';
type AgreementRequestStatus = 'accepted' | 'countered' | 'declined' | 'pending';
type AgreementRequestType = 'schedule_change' | 'expense_review' | 'document_request';
type FamilyFileFolder = 'receipts' | 'diary' | 'docs';
type PrivacyRequestType = 'account_deletion' | 'data_export';
type PrivacyRequestStatus = 'completed' | 'in_review' | 'pending' | 'rejected';

type RevenueCatEvent = {
  app_user_id?: string;
  product_id?: string;
  entitlement_ids?: string[] | null;
  store?: string;
  type?: string;
  expiration_at_ms?: number | null;
  subscriber_attributes?: Record<string, { value?: unknown } | undefined>;
};

const MANAGER_ROLES: FamilyRole[] = ['payer', 'coParent', 'guardian'];
const ASSIGNABLE_MEMBER_ROLES: FamilyRole[] = ['coParent', 'guardian', 'viewer'];
const AGREEMENT_REQUEST_TYPES: AgreementRequestType[] = [
  'schedule_change',
  'expense_review',
  'document_request'
];
const AGREEMENT_RESPONSE_STATUSES: AgreementRequestStatus[] = [
  'accepted',
  'countered',
  'declined'
];
const OPEN_PRIVACY_REQUEST_STATUSES = ['pending', 'in_review'];
const PRIVACY_REQUEST_TYPES: PrivacyRequestType[] = ['data_export', 'account_deletion'];
const PRIVACY_REQUEST_STATUSES: PrivacyRequestStatus[] = [
  'completed',
  'in_review',
  'pending',
  'rejected'
];
const FAMILY_FILE_FOLDERS: FamilyFileFolder[] = ['receipts', 'diary', 'docs'];
const MAX_FAMILY_FILE_SIZE_BYTES = 10 * 1024 * 1024;

export const createFamilySpace = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyName = requireString(request.data?.familyName, 'familyName');
    const displayName = requireString(request.data?.displayName, 'displayName');
    const childName = optionalString(request.data?.childName);
    const familyRef = db.collection('families').doc();
    const memberRef = familyRef.collection('members').doc(uid);
    const childRef = childName ? familyRef.collection('children').doc() : null;

    await db.runTransaction(async (transaction) => {
      transaction.set(familyRef, {
        name: familyName,
        createdByUserId: uid,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(memberRef, {
        role: 'payer',
        displayName,
        invitedByUserId: null,
        joinedAt: FieldValue.serverTimestamp(),
        isActive: true
      });

      if (childRef && childName) {
        transaction.set(childRef, {
          displayName: childName,
          birthDate: null,
          avatarLabel: childName.slice(0, 1).toUpperCase(),
          isActive: true,
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp()
        });
      }

      transaction.set(db.doc(`users/${uid}`), {
        activeFamilyId: familyRef.id,
        updatedAt: FieldValue.serverTimestamp()
      }, { merge: true });
      transaction.set(familyRef.collection('audit_entries').doc(), {
        actorUserId: uid,
        action: 'family.created',
        resourceType: 'families',
        resourceId: familyRef.id,
        createdAt: FieldValue.serverTimestamp()
      });
    });

    return {
      familyId: familyRef.id,
      childId: childRef?.id ?? null
    };
  }
);

export const createInviteCode = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const role = await getMemberRole(familyId, uid);

    if (!MANAGER_ROLES.includes(role)) {
      throw new HttpsError('permission-denied', 'Only family managers can create invites.');
    }

    const code = await createUniqueInviteCode();
    const expiresAt = Timestamp.fromDate(new Date(Date.now() + 7 * 24 * 60 * 60 * 1000));

    await db.doc(`family_invites/${code}`).set({
      familyId,
      createdByUserId: uid,
      createdAt: FieldValue.serverTimestamp(),
      acceptedAt: null,
      expiresAt,
      isActive: true
    });
    await writeAuditEntry(familyId, uid, 'invite.created', 'family_invites', code);

    return {
      code,
      expiresAt: expiresAt.toMillis()
    };
  }
);

export const acceptInviteCode = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const code = requireString(request.data?.inviteCode, 'inviteCode').toUpperCase();
    const displayName = requireString(request.data?.displayName, 'displayName');
    const inviteRef = db.doc(`family_invites/${code}`);

    return db.runTransaction(async (transaction) => {
      const inviteSnapshot = await transaction.get(inviteRef);

      if (!inviteSnapshot.exists) {
        throw new HttpsError('not-found', 'Invite code not found.');
      }

      const invite = inviteSnapshot.data() as {
        familyId?: string;
        createdByUserId?: string;
        expiresAt?: Timestamp;
        isActive?: boolean;
      };

      if (!invite.familyId || invite.isActive !== true) {
        throw new HttpsError('failed-precondition', 'Invite code is not active.');
      }

      if (invite.expiresAt && invite.expiresAt.toMillis() < Date.now()) {
        throw new HttpsError('deadline-exceeded', 'Invite code expired.');
      }

      const memberRef = db.doc(`families/${invite.familyId}/members/${uid}`);
      const memberSnapshot = await transaction.get(memberRef);

      if (memberSnapshot.exists) {
        throw new HttpsError('already-exists', 'This user already belongs to the family.');
      }

      transaction.set(memberRef, {
        role: 'coParent',
        displayName,
        invitedByUserId: invite.createdByUserId ?? null,
        inviteCode: code,
        joinedAt: FieldValue.serverTimestamp(),
        isActive: true
      });
      transaction.set(
        inviteRef,
        {
          acceptedAt: FieldValue.serverTimestamp(),
          acceptedByUserId: uid,
          isActive: false
        },
        { merge: true }
      );
      transaction.set(db.collection(`families/${invite.familyId}/audit_entries`).doc(), {
        actorUserId: uid,
        action: 'invite.accepted',
        resourceType: 'family_invites',
        resourceId: code,
        createdAt: FieldValue.serverTimestamp()
      });

      return {
        familyId: invite.familyId
      };
    });
  }
);

export const createChildProfile = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const displayName = requireString(request.data?.displayName, 'displayName').slice(0, 80);
    const birthDate = optionalIsoDate(request.data?.birthDate, 'birthDate');

    await assertCanUseEssentialCore(familyId, uid);

    const childRef = db.collection(`families/${familyId}/children`).doc();
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      transaction.set(childRef, {
        displayName,
        birthDate,
        avatarLabel: displayName.slice(0, 1).toUpperCase(),
        isActive: true,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'child.created',
        resourceType: 'children',
        resourceId: childRef.id,
        createdAt: FieldValue.serverTimestamp()
      });
    });

    return {
      childId: childRef.id
    };
  }
);

export const updateFamilyMemberRole = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const memberUserId = requireFirestoreId(request.data?.memberUserId, 'memberUserId');
    const role = requireAssignableMemberRole(request.data?.role);

    if (memberUserId === uid) {
      throw new HttpsError('failed-precondition', 'You cannot change your own family role.');
    }

    await assertCanAdministerFamilyMembers(familyId, uid);

    const memberRef = db.doc(`families/${familyId}/members/${memberUserId}`);
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      const memberSnapshot = await transaction.get(memberRef);

      if (!memberSnapshot.exists || memberSnapshot.data()?.isActive !== true) {
        throw new HttpsError('not-found', 'Family member not found.');
      }

      const currentRole = memberSnapshot.data()?.role;

      if (currentRole === 'payer') {
        throw new HttpsError('failed-precondition', 'The payer role cannot be changed here.');
      }

      if (!ASSIGNABLE_MEMBER_ROLES.includes(currentRole as FamilyRole)) {
        throw new HttpsError('failed-precondition', 'Invalid member role.');
      }

      transaction.update(memberRef, {
        role,
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'member.role_updated',
        resourceType: 'members',
        resourceId: memberUserId,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          previousRole: currentRole,
          nextRole: role
        }
      });
    });

    return {
      memberUserId,
      role
    };
  }
);

export const deactivateFamilyMember = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const memberUserId = requireFirestoreId(request.data?.memberUserId, 'memberUserId');

    if (memberUserId === uid) {
      throw new HttpsError('failed-precondition', 'You cannot deactivate your own family access.');
    }

    await assertCanAdministerFamilyMembers(familyId, uid);

    const memberRef = db.doc(`families/${familyId}/members/${memberUserId}`);
    const subscriptionRef = db.doc(`families/${familyId}/subscriptions/current`);
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      const [memberSnapshot, subscriptionSnapshot] = await Promise.all([
        transaction.get(memberRef),
        transaction.get(subscriptionRef)
      ]);

      if (!memberSnapshot.exists || memberSnapshot.data()?.isActive !== true) {
        throw new HttpsError('not-found', 'Family member not found.');
      }

      const currentRole = memberSnapshot.data()?.role;
      const subscription = subscriptionSnapshot.data();

      if (currentRole === 'payer') {
        throw new HttpsError('failed-precondition', 'The payer role cannot be deactivated here.');
      }

      if (
        optionalString(subscription?.payerUserId) === memberUserId &&
        subscriptionAllowsCurrentAccess(subscription)
      ) {
        throw new HttpsError('failed-precondition', 'The active subscription payer cannot be deactivated.');
      }

      transaction.update(memberRef, {
        isActive: false,
        deactivatedAt: FieldValue.serverTimestamp(),
        deactivatedByUserId: uid,
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'member.deactivated',
        resourceType: 'members',
        resourceId: memberUserId,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          previousRole: currentRole
        }
      });
    });

    return {
      isActive: false,
      memberUserId
    };
  }
);

export const handleRevenueCatWebhook = onRequest(
  {
    region: 'us-central1',
    secrets: [revenueCatWebhookAuthHeader]
  },
  async (request, response) => {
    if (request.method !== 'POST') {
      response.status(405).json({ error: 'method_not_allowed' });
      return;
    }

    const expectedAuthHeader = revenueCatWebhookAuthHeader.value();
    const actualAuthHeader = request.header('authorization');

    if (!expectedAuthHeader || actualAuthHeader !== expectedAuthHeader) {
      response.status(401).json({ error: 'unauthorized' });
      return;
    }

    const event = request.body?.event as RevenueCatEvent | undefined;

    if (!event?.app_user_id || !event.type) {
      response.status(400).json({ error: 'invalid_event' });
      return;
    }

    await applyRevenueCatEvent(event);
    response.status(200).json({ received: true });
  }
);

export const grantEmulatorEssentialAccess = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    if (process.env.FUNCTIONS_EMULATOR !== 'true') {
      throw new HttpsError('permission-denied', 'This helper is only available in Firebase emulators.');
    }

    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');

    await getMemberRole(familyId, uid);

    const currentPeriodEndsAt = Timestamp.fromDate(
      new Date(Date.now() + 14 * 24 * 60 * 60 * 1000)
    );
    const subscriptionRef = db.doc(`families/${familyId}/subscriptions/current`);

    await subscriptionRef.set(
      {
        payerUserId: uid,
        planId: 'essential_monthly',
        status: 'trialing',
        store: 'prototype',
        currentPeriodEndsAt,
        entitlements: ['essential_access'],
        revenueCatEventType: 'EMULATOR_GRANT',
        revenueCatProductId: 'essential_monthly',
        updatedAt: FieldValue.serverTimestamp()
      },
      { merge: true }
    );
    await writeAuditEntry(
      familyId,
      uid,
      'billing.emulator_trial_granted',
      'subscriptions',
      'current'
    );

    return {
      currentPeriodEndsAt: currentPeriodEndsAt.toMillis(),
      entitlements: ['essential_access'],
      familyId,
      planId: 'essential_monthly',
      status: 'trialing'
    };
  }
);

export const requestAccountDeletion = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const activeFamilyId = optionalString(request.data?.activeFamilyId);

    return createPrivacyRequest({
      activeFamilyId,
      email: optionalString(request.auth?.token.email),
      type: 'account_deletion',
      uid
    });
  }
);

export const requestDataExport = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const activeFamilyId = optionalString(request.data?.activeFamilyId);

    return createPrivacyRequest({
      activeFamilyId,
      email: optionalString(request.auth?.token.email),
      type: 'data_export',
      uid
    });
  }
);

export const getMyPrivacyRequests = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const snapshots = await Promise.all(
      PRIVACY_REQUEST_TYPES.map((type) =>
        db.doc(`privacy_requests/${getPrivacyRequestId(uid, type)}`).get()
      )
    );

    return {
      requests: snapshots
        .filter((snapshot) => snapshot.exists)
        .map((snapshot) => {
          const data = snapshot.data();

          return {
            requestId: snapshot.id,
            status: readPrivacyRequestStatus(data?.status),
            type: readPrivacyRequestType(data?.type)
          };
        })
    };
  }
);

export const createFamilyEvent = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const childId = requireFirestoreId(request.data?.childId, 'childId');
    const title = requireString(request.data?.title, 'title').slice(0, 120);
    const date = requireIsoDate(request.data?.date, 'date');
    const time = optionalString(request.data?.time)?.slice(0, 20) ?? null;
    const location = optionalString(request.data?.location)?.slice(0, 160) ?? null;

    await assertCanUseEssentialCore(familyId, uid);
    await assertActiveChildProfile(familyId, childId);

    const eventRef = db.collection(`families/${familyId}/events`).doc();
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      transaction.set(eventRef, {
        childId,
        title,
        date,
        time,
        location,
        status: 'confirmed',
        createdByUserId: uid,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'event.created',
        resourceType: 'events',
        resourceId: eventRef.id,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          childId,
          date
        }
      });
    });

    return {
      eventId: eventRef.id
    };
  }
);

export const createFamilyExpense = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const childId = requireFirestoreId(request.data?.childId, 'childId');
    const description = requireString(request.data?.description, 'description').slice(0, 240);
    const amountMXN = requireMoneyAmount(request.data?.amountMXN, 'amountMXN');

    await assertCanUseEssentialCore(familyId, uid);
    await assertActiveChildProfile(familyId, childId);

    const expenseRef = db.collection(`families/${familyId}/expenses`).doc();
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      transaction.set(expenseRef, {
        childId,
        description,
        amountMXN,
        paidByUserId: uid,
        status: 'pending',
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'expense.created',
        resourceType: 'expenses',
        resourceId: expenseRef.id,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          amountMXN,
          childId
        }
      });
    });

    return {
      expenseId: expenseRef.id
    };
  }
);

export const createAgreementRequest = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const childId = requireFirestoreId(request.data?.childId, 'childId');
    const assignedToUserId = requireFirestoreId(request.data?.assignedToUserId, 'assignedToUserId');
    const type = requireAgreementRequestType(request.data?.type);
    const title = requireString(request.data?.title, 'title').slice(0, 120);
    const description = requireString(request.data?.description, 'description').slice(0, 1200);

    await assertCanUseEssentialCore(familyId, uid);
    await assertActiveFamilyMember(familyId, assignedToUserId);
    await assertActiveChildProfile(familyId, childId);

    const agreementRef = db.collection(`families/${familyId}/agreement_requests`).doc();
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      transaction.set(agreementRef, {
        childId,
        type,
        title,
        description,
        createdByUserId: uid,
        assignedToUserId,
        status: 'pending',
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'agreement.created',
        resourceType: 'agreement_requests',
        resourceId: agreementRef.id,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          assignedToUserId,
          type
        }
      });
    });

    return {
      agreementId: agreementRef.id
    };
  }
);

export const respondToAgreementRequest = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const agreementId = requireFirestoreId(request.data?.agreementId, 'agreementId');
    const status = requireAgreementResponseStatus(request.data?.status);

    await assertCanUseEssentialCore(familyId, uid);

    const agreementRef = db.doc(`families/${familyId}/agreement_requests/${agreementId}`);
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      const agreementSnapshot = await transaction.get(agreementRef);

      if (!agreementSnapshot.exists) {
        throw new HttpsError('not-found', 'Agreement request not found.');
      }

      const agreement = agreementSnapshot.data();

      if (agreement?.assignedToUserId !== uid) {
        throw new HttpsError('permission-denied', 'Only the assigned adult can respond.');
      }

      if (agreement?.status !== 'pending') {
        throw new HttpsError('failed-precondition', 'Agreement request is not pending.');
      }

      transaction.update(agreementRef, {
        status,
        updatedAt: FieldValue.serverTimestamp()
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: `agreement.${status}`,
        resourceType: 'agreement_requests',
        resourceId: agreementId,
        createdAt: FieldValue.serverTimestamp()
      });
    });

    return {
      agreementId,
      status
    };
  }
);

export const registerFamilyFile = onCall(
  {
    region: 'us-central1'
  },
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const familyId = requireString(request.data?.familyId, 'familyId');
    const fileId = requireFirestoreId(request.data?.fileId, 'fileId');
    const folder = requireFamilyFileFolder(request.data?.folder);
    const displayName = requireString(request.data?.displayName, 'displayName').slice(0, 160);
    const requestedContentType = requireString(request.data?.contentType, 'contentType');
    const requestedSize = requireNumber(request.data?.size, 'size');
    const storagePath = requireString(request.data?.storagePath, 'storagePath');

    validateFamilyFileInput({
      familyId,
      fileId,
      folder,
      requestedContentType,
      requestedSize,
      storagePath
    });
    await assertCanUseEssentialCore(familyId, uid);

    const uploaded = await verifyUploadedStorageObject(storagePath);
    const contentType = uploaded.contentType ?? requestedContentType;
    const size = uploaded.size ?? requestedSize;

    validateFamilyFileInput({
      familyId,
      fileId,
      folder,
      requestedContentType: contentType,
      requestedSize: size,
      storagePath
    });

    const fileRef = db.doc(`families/${familyId}/files/${fileId}`);
    const auditRef = db.collection(`families/${familyId}/audit_entries`).doc();

    await db.runTransaction(async (transaction) => {
      const existingFile = await transaction.get(fileRef);

      if (existingFile.exists) {
        throw new HttpsError('already-exists', 'File metadata already exists.');
      }

      transaction.set(fileRef, {
        contentType,
        createdAt: FieldValue.serverTimestamp(),
        createdByUserId: uid,
        displayName,
        folder,
        size,
        storagePath
      });
      transaction.set(auditRef, {
        actorUserId: uid,
        action: 'file.uploaded',
        resourceType: 'files',
        resourceId: fileId,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          contentType,
          folder,
          size,
          storagePath
        }
      });
    });

    return {
      contentType,
      displayName,
      fileId,
      folder,
      size,
      storagePath
    };
  }
);

async function applyRevenueCatEvent(event: RevenueCatEvent) {
  const familyId = requireString(event.app_user_id, 'app_user_id');
  const eventType = requireString(event.type, 'type');
  const planId = normalizePlanId(event.product_id);
  const entitlements = normalizeEntitlements(event.entitlement_ids);
  const status = normalizeSubscriptionStatus(eventType);
  const expiresAt = event.expiration_at_ms
    ? Timestamp.fromMillis(event.expiration_at_ms)
    : null;
  const purchaserUserId = await resolvePurchaserUserId(familyId, event);
  const subscriptionRef = db.doc(`families/${familyId}/subscriptions/current`);
  const existingSubscription = await subscriptionRef.get();
  const existingPayerUserId = optionalString(existingSubscription.data()?.payerUserId);

  await subscriptionRef.set(
    {
      payerUserId: purchaserUserId ?? existingPayerUserId,
      planId,
      status,
      store: event.store ?? 'revenuecat',
      currentPeriodEndsAt: expiresAt,
      entitlements,
      revenueCatEventType: eventType,
      revenueCatProductId: event.product_id ?? null,
      updatedAt: FieldValue.serverTimestamp()
    },
    { merge: true }
  );
  await writeAuditEntry(
    familyId,
    'revenuecat',
    `billing.${eventType.toLowerCase()}`,
    'subscriptions',
    'current'
  );
}

async function resolvePurchaserUserId(familyId: string, event: RevenueCatEvent) {
  const purchaserUserId = optionalString(
    event.subscriber_attributes?.coparenting_purchaser_uid?.value
  );

  if (!purchaserUserId) {
    return null;
  }

  const memberSnapshot = await db.doc(`families/${familyId}/members/${purchaserUserId}`).get();

  if (!memberSnapshot.exists || memberSnapshot.data()?.isActive !== true) {
    return null;
  }

  return purchaserUserId;
}

async function createPrivacyRequest(input: {
  activeFamilyId: string | null;
  email: string | null;
  type: PrivacyRequestType;
  uid: string;
}) {
  if (input.activeFamilyId) {
    await getMemberRole(input.activeFamilyId, input.uid);
  }

  const requestId = getPrivacyRequestId(input.uid, input.type);
  const requestRef = db.doc(`privacy_requests/${requestId}`);

  return db.runTransaction(async (transaction) => {
    const existingSnapshot = await transaction.get(requestRef);

    if (existingSnapshot.exists) {
      const existing = existingSnapshot.data();
      const existingStatus = existing?.status;

      if (
        typeof existingStatus === 'string' &&
        OPEN_PRIVACY_REQUEST_STATUSES.includes(existingStatus)
      ) {
        return {
          requestId,
          status: existingStatus,
          type: input.type
        };
      }
    }

    transaction.set(requestRef, {
      activeFamilyId: input.activeFamilyId,
      createdAt: FieldValue.serverTimestamp(),
      email: input.email,
      source: 'mobile_app',
      status: 'pending',
      type: input.type,
      updatedAt: FieldValue.serverTimestamp(),
      userId: input.uid
    });

    if (input.activeFamilyId) {
      transaction.set(db.collection(`families/${input.activeFamilyId}/audit_entries`).doc(), {
        actorUserId: input.uid,
        action: `privacy.${input.type}.requested`,
        resourceType: 'privacy_requests',
        resourceId: requestId,
        createdAt: FieldValue.serverTimestamp()
      });
    }

    return {
      requestId,
      status: 'pending',
      type: input.type
    };
  });
}

async function getMemberRole(familyId: string, uid: string): Promise<FamilyRole> {
  const memberSnapshot = await db.doc(`families/${familyId}/members/${uid}`).get();

  if (!memberSnapshot.exists || memberSnapshot.data()?.isActive !== true) {
    throw new HttpsError('permission-denied', 'User is not an active family member.');
  }

  const role = memberSnapshot.data()?.role;

  if (!['payer', 'coParent', 'guardian', 'viewer'].includes(role)) {
    throw new HttpsError('failed-precondition', 'Invalid member role.');
  }

  return role as FamilyRole;
}

async function assertCanUseEssentialCore(familyId: string, uid: string) {
  const role = await getMemberRole(familyId, uid);

  if (!MANAGER_ROLES.includes(role)) {
    throw new HttpsError('permission-denied', 'Only family managers can use this feature.');
  }

  const subscriptionSnapshot = await db.doc(`families/${familyId}/subscriptions/current`).get();
  const subscription = subscriptionSnapshot.data();
  const entitlements = subscription?.entitlements;
  const hasEssentialAccess =
    Array.isArray(entitlements) && entitlements.includes('essential_access');

  if (!hasEssentialAccess || !subscriptionAllowsCurrentAccess(subscription)) {
    throw new HttpsError('failed-precondition', 'Family does not have usable essential access.');
  }
}

async function assertCanAdministerFamilyMembers(familyId: string, uid: string) {
  const role = await getMemberRole(familyId, uid);

  if (role === 'payer') {
    return;
  }

  const subscriptionSnapshot = await db.doc(`families/${familyId}/subscriptions/current`).get();
  const subscription = subscriptionSnapshot.data();

  if (optionalString(subscription?.payerUserId) === uid) {
    return;
  }

  throw new HttpsError('permission-denied', 'Only the family payer can manage adults.');
}

async function assertActiveFamilyMember(familyId: string, uid: string) {
  await getMemberRole(familyId, uid);
}

async function assertActiveChildProfile(familyId: string, childId: string) {
  const childSnapshot = await db.doc(`families/${familyId}/children/${childId}`).get();

  if (!childSnapshot.exists || childSnapshot.data()?.isActive !== true) {
    throw new HttpsError('failed-precondition', 'Child profile is not active.');
  }
}

async function verifyUploadedStorageObject(storagePath: string) {
  try {
    const [metadata] = await getStorage().bucket().file(storagePath).getMetadata();
    const size = Number(metadata.size ?? 0);
    const contentType = optionalString(metadata.contentType);

    return {
      contentType,
      size: Number.isFinite(size) ? size : null
    };
  } catch (error) {
    throw new HttpsError('failed-precondition', 'Uploaded file was not found in Storage.');
  }
}

function validateFamilyFileInput(input: {
  familyId: string;
  fileId: string;
  folder: FamilyFileFolder;
  requestedContentType: string;
  requestedSize: number;
  storagePath: string;
}) {
  const expectedPrefix = `families/${input.familyId}/${input.folder}/${input.fileId}-`;

  if (
    !input.storagePath.startsWith(expectedPrefix) ||
    input.storagePath.includes('..') ||
    input.storagePath.includes('//') ||
    input.storagePath.includes('\\') ||
    input.storagePath.length > 512
  ) {
    throw new HttpsError('invalid-argument', 'Invalid storagePath.');
  }

  if (!isAllowedFamilyFileContentType(input.requestedContentType)) {
    throw new HttpsError('invalid-argument', 'Only images and PDF files are allowed.');
  }

  if (input.requestedSize < 0 || input.requestedSize >= MAX_FAMILY_FILE_SIZE_BYTES) {
    throw new HttpsError('invalid-argument', 'File must be smaller than 10 MB.');
  }
}

function isAllowedFamilyFileContentType(contentType: string) {
  return contentType.startsWith('image/') || contentType === 'application/pdf';
}

function requireFamilyFileFolder(value: unknown): FamilyFileFolder {
  const folder = requireString(value, 'folder');

  if (!FAMILY_FILE_FOLDERS.includes(folder as FamilyFileFolder)) {
    throw new HttpsError('invalid-argument', 'Invalid family file folder.');
  }

  return folder as FamilyFileFolder;
}

function requireAgreementRequestType(value: unknown): AgreementRequestType {
  const type = requireString(value, 'type');

  if (!AGREEMENT_REQUEST_TYPES.includes(type as AgreementRequestType)) {
    throw new HttpsError('invalid-argument', 'Invalid agreement request type.');
  }

  return type as AgreementRequestType;
}

function requireAgreementResponseStatus(value: unknown): AgreementRequestStatus {
  const status = requireString(value, 'status');

  if (!AGREEMENT_RESPONSE_STATUSES.includes(status as AgreementRequestStatus)) {
    throw new HttpsError('invalid-argument', 'Invalid agreement response status.');
  }

  return status as AgreementRequestStatus;
}

function readPrivacyRequestType(value: unknown): PrivacyRequestType {
  return PRIVACY_REQUEST_TYPES.includes(value as PrivacyRequestType)
    ? (value as PrivacyRequestType)
    : 'data_export';
}

function readPrivacyRequestStatus(value: unknown): PrivacyRequestStatus {
  return PRIVACY_REQUEST_STATUSES.includes(value as PrivacyRequestStatus)
    ? (value as PrivacyRequestStatus)
    : 'pending';
}

function requireAssignableMemberRole(value: unknown): FamilyRole {
  const role = requireString(value, 'role');

  if (!ASSIGNABLE_MEMBER_ROLES.includes(role as FamilyRole)) {
    throw new HttpsError('invalid-argument', 'Invalid assignable family role.');
  }

  return role as FamilyRole;
}

function requireFirestoreId(value: unknown, field: string) {
  const id = requireString(value, field);

  if (!/^[A-Za-z0-9_-]{6,80}$/.test(id)) {
    throw new HttpsError('invalid-argument', `${field} is invalid.`);
  }

  return id;
}

function requireNumber(value: unknown, field: string) {
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new HttpsError('invalid-argument', `${field} is required.`);
  }

  return value;
}

function requireMoneyAmount(value: unknown, field: string) {
  const amount = requireNumber(value, field);

  if (amount < 0 || amount > 1000000) {
    throw new HttpsError('invalid-argument', `${field} is invalid.`);
  }

  return Math.round(amount * 100) / 100;
}

function requireIsoDate(value: unknown, field: string) {
  const date = requireString(value, field);

  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    throw new HttpsError('invalid-argument', `${field} must use YYYY-MM-DD format.`);
  }

  return date;
}

function subscriptionAllowsCurrentAccess(subscription: { status?: unknown; currentPeriodEndsAt?: unknown } | undefined) {
  const status = subscription?.status;
  const periodEndsAt = subscription?.currentPeriodEndsAt;

  return status === 'active' ||
    status === 'trialing' ||
    (
      status === 'canceled' &&
      periodEndsAt instanceof Timestamp &&
      periodEndsAt.toMillis() > Date.now()
    );
}

function optionalIsoDate(value: unknown, field: string) {
  if (value == null) {
    return null;
  }

  const date = requireString(value, field);

  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    throw new HttpsError('invalid-argument', `${field} must use YYYY-MM-DD format.`);
  }

  return date;
}

function getPrivacyRequestId(uid: string, type: PrivacyRequestType) {
  return `${Buffer.from(uid).toString('base64url')}_${type}`;
}

async function createUniqueInviteCode() {
  for (let attempt = 0; attempt < 5; attempt += 1) {
    const code = randomBytes(4).toString('hex').toUpperCase();
    const snapshot = await db.doc(`family_invites/${code}`).get();

    if (!snapshot.exists) {
      return code;
    }
  }

  throw new HttpsError('resource-exhausted', 'Could not generate a unique invite code.');
}

async function writeAuditEntry(
  familyId: string,
  actorUserId: string,
  action: string,
  resourceType: string,
  resourceId: string
) {
  await db.collection(`families/${familyId}/audit_entries`).add({
    actorUserId,
    action,
    resourceType,
    resourceId,
    createdAt: FieldValue.serverTimestamp()
  });
}

function requireUid(uid: string | undefined) {
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Authentication required.');
  }

  return uid;
}

function requireString(value: unknown, field: string) {
  if (typeof value !== 'string' || value.trim().length === 0) {
    throw new HttpsError('invalid-argument', `${field} is required.`);
  }

  return value.trim();
}

function optionalString(value: unknown) {
  if (typeof value !== 'string') {
    return null;
  }

  const trimmed = value.trim();

  return trimmed.length > 0 ? trimmed : null;
}

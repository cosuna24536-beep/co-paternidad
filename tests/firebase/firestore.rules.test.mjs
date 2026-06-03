import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, describe, it } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment
} from '@firebase/rules-unit-testing';

const PROJECT_ID = 'demo-coparenting-mx';
let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: await readFile('firestore.rules', 'utf8'),
      host: '127.0.0.1',
      port: 8080
    }
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

describe('CoParenting MX Firestore rules', () => {
  it('blocks client-side family and payer member creation', async () => {
    const db = testEnv.authenticatedContext('user_mama').firestore();
    const batch = db.batch();

    batch.set(db.doc('families/family_001'), {
      name: 'Familia de Sofia',
      createdByUserId: 'user_mama',
      createdAt: new Date(),
      updatedAt: new Date()
    });
    batch.set(db.doc('families/family_001/members/user_mama'), {
      role: 'payer',
      displayName: 'Mama',
      invitedByUserId: null,
      joinedAt: new Date(),
      isActive: true
    });

    await assertFails(batch.commit());
  });

  it('blocks anonymous and non-member family reads', async () => {
    await seedFamily();

    const anonymous = testEnv.unauthenticatedContext().firestore();
    const outsider = testEnv.authenticatedContext('user_extra').firestore();
    const member = testEnv.authenticatedContext('user_mama').firestore();

    await assertFails(anonymous.doc('families/family_001').get());
    await assertFails(outsider.doc('families/family_001').get());
    await assertSucceeds(member.doc('families/family_001').get());
  });

  it('keeps family and member updates backend-only while allowing active members to read them', async () => {
    await seedFamily({ viewer: true });

    const payer = testEnv.authenticatedContext('user_mama').firestore();
    const viewer = testEnv.authenticatedContext('user_viewer').firestore();

    await assertFails(
      payer.doc('families/family_001').update({
        name: 'Familia actualizada',
        updatedAt: new Date()
      })
    );
    await assertFails(
      payer.doc('families/family_001/members/user_viewer').update({
        role: 'guardian',
        isActive: true
      })
    );
    await assertSucceeds(viewer.doc('families/family_001/members/user_mama').get());
  });

  it('keeps child profile writes backend-only while allowing active members to read them', async () => {
    await seedFamily({ essential: true, viewer: true });

    const payer = testEnv.authenticatedContext('user_mama').firestore();
    const viewer = testEnv.authenticatedContext('user_viewer').firestore();
    const outsider = testEnv.authenticatedContext('user_extra').firestore();

    await assertFails(
      payer.doc('families/family_001/children/child_sofia').set({
        displayName: 'Sofia',
        birthDate: null,
        avatarLabel: 'S',
        isActive: true,
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );
    await assertFails(
      viewer.doc('families/family_001/children/child_view').set({
        displayName: 'Vista',
        isActive: true
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('families/family_001/children/child_sofia').set({
        displayName: 'Sofia',
        birthDate: null,
        avatarLabel: 'S',
        isActive: true,
        createdAt: new Date(),
        updatedAt: new Date()
      });
    });

    await assertSucceeds(payer.doc('families/family_001/children/child_sofia').get());
    await assertSucceeds(viewer.doc('families/family_001/children/child_sofia').get());
    await assertFails(outsider.doc('families/family_001/children/child_sofia').get());
  });

  it('keeps subscription and audit writes backend-only', async () => {
    await seedFamily();
    const payer = testEnv.authenticatedContext('user_mama').firestore();

    await assertFails(
      payer.doc('families/family_001/subscriptions/current').set({
        payerUserId: 'user_mama',
        planId: 'essential_monthly',
        status: 'active',
        entitlements: ['essential_access']
      })
    );
    await assertFails(
      payer.doc('families/family_001/audit_entries/audit_001').set({
        actorUserId: 'user_mama',
        action: 'manual_write',
        createdAt: new Date()
      })
    );
  });

  it('blocks core writes until the family has usable essential access', async () => {
    await seedFamily();
    const payer = testEnv.authenticatedContext('user_mama').firestore();

    await assertFails(
      payer.doc('families/family_001/events/event_without_sub').set({
        childId: 'child_sofia',
        title: 'Cita escolar',
        date: '2026-05-27',
        status: 'confirmed',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );
    await assertFails(
      payer.doc('families/family_001/expenses/expense_without_sub').set({
        childId: 'child_sofia',
        description: 'Material escolar',
        amountMXN: 250,
        paidByUserId: 'user_mama',
        status: 'pending',
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );
  });

  it('keeps event and expense writes backend-only while allowing active members to read them', async () => {
    await seedFamily({ essential: true });
    const payer = testEnv.authenticatedContext('user_mama').firestore();

    await assertFails(
      payer.doc('families/family_001/events/event_001').set({
        childId: 'child_sofia',
        title: 'Cita escolar',
        date: '2026-05-27',
        time: '16:00',
        location: 'Escuela',
        status: 'confirmed',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );
    await assertFails(
      payer.doc('families/family_001/expenses/expense_001').set({
        childId: 'child_sofia',
        description: 'Material escolar',
        amountMXN: 250,
        paidByUserId: 'user_mama',
        status: 'pending',
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();
      await adminDb.doc('families/family_001/events/event_001').set({
        childId: 'child_sofia',
        title: 'Cita escolar',
        date: '2026-05-27',
        time: '16:00',
        location: 'Escuela',
        status: 'confirmed',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        updatedAt: new Date()
      });
      await adminDb.doc('families/family_001/expenses/expense_001').set({
        childId: 'child_sofia',
        description: 'Material escolar',
        amountMXN: 250,
        paidByUserId: 'user_mama',
        status: 'pending',
        createdAt: new Date(),
        updatedAt: new Date()
      });
    });

    await assertSucceeds(payer.doc('families/family_001/events/event_001').get());
    await assertSucceeds(payer.doc('families/family_001/expenses/expense_001').get());
  });

  it('keeps file metadata backend-only while allowing active members to read it', async () => {
    await seedFamily({ essential: true, viewer: true });
    const payer = testEnv.authenticatedContext('user_mama').firestore();
    const viewer = testEnv.authenticatedContext('user_viewer').firestore();

    await assertFails(
      payer.doc('families/family_001/files/file_001').set({
        contentType: 'application/pdf',
        createdAt: new Date(),
        createdByUserId: 'user_mama',
        displayName: 'sentencia.pdf',
        folder: 'docs',
        size: 2048,
        storagePath: 'families/family_001/docs/file_001-sentencia.pdf'
      })
    );
    await assertFails(
      viewer.doc('families/family_001/files/file_viewer').set({
        contentType: 'image/png',
        createdAt: new Date(),
        createdByUserId: 'user_viewer',
        displayName: 'ticket.png',
        folder: 'receipts',
        size: 1024,
        storagePath: 'families/family_001/receipts/file_viewer-ticket.png'
      })
    );
    await assertFails(
      payer.doc('families/family_001/files/file_script').set({
        contentType: 'application/javascript',
        createdAt: new Date(),
        createdByUserId: 'user_mama',
        displayName: 'script.js',
        folder: 'docs',
        size: 1024,
        storagePath: 'families/family_001/docs/file_script-script.js'
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('families/family_001/files/file_001').set({
        contentType: 'application/pdf',
        createdAt: new Date(),
        createdByUserId: 'user_mama',
        displayName: 'sentencia.pdf',
        folder: 'docs',
        size: 2048,
        storagePath: 'families/family_001/docs/file_001-sentencia.pdf'
      });
    });

    await assertSucceeds(payer.doc('families/family_001/files/file_001').get());
    await assertSucceeds(viewer.doc('families/family_001/files/file_001').get());
  });

  it('keeps agreement request writes backend-only while allowing active members to read them', async () => {
    await seedFamily({ essential: true, viewer: true });
    const payer = testEnv.authenticatedContext('user_mama').firestore();
    const viewer = testEnv.authenticatedContext('user_viewer').firestore();

    await assertFails(
      payer.doc('families/family_001/agreement_requests/agreement_001').set({
        childId: 'child_sofia',
        type: 'schedule_change',
        title: 'Cambio',
        description: 'Cambio de horario',
        createdByUserId: 'user_mama',
        assignedToUserId: 'user_mama',
        status: 'pending',
        createdAt: new Date(),
        updatedAt: new Date()
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('families/family_001/agreement_requests/agreement_001').set({
        childId: 'child_sofia',
        type: 'schedule_change',
        title: 'Cambio',
        description: 'Cambio de horario',
        createdByUserId: 'user_mama',
        assignedToUserId: 'user_mama',
        status: 'pending',
        createdAt: new Date(),
        updatedAt: new Date()
      });
    });

    await assertSucceeds(payer.doc('families/family_001/agreement_requests/agreement_001').get());
    await assertSucceeds(viewer.doc('families/family_001/agreement_requests/agreement_001').get());
    await assertFails(
      payer.doc('families/family_001/agreement_requests/agreement_001').update({
        status: 'accepted',
        updatedAt: new Date()
      })
    );
  });

  it('keeps invite docs and invite acceptance backend-only', async () => {
    await seedFamily();

    const payer = testEnv.authenticatedContext('user_mama').firestore();
    await assertFails(
      payer.doc('family_invites/ABC123').set({
        familyId: 'family_001',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        acceptedAt: null,
        isActive: true
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('family_invites/ABC123').set({
        familyId: 'family_001',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        acceptedAt: null,
        expiresAt: new Date(Date.now() + 86400000),
        isActive: true
      });
    });

    const papa = testEnv.authenticatedContext('user_papa').firestore();
    const batch = papa.batch();
    batch.set(papa.doc('families/family_001/members/user_papa'), {
      role: 'coParent',
      displayName: 'Papa',
      invitedByUserId: 'user_mama',
      inviteCode: 'ABC123',
      joinedAt: new Date(),
      isActive: true
    });
    batch.set(
      papa.doc('family_invites/ABC123'),
      {
        familyId: 'family_001',
        createdByUserId: 'user_mama',
        createdAt: new Date(),
        acceptedAt: new Date(),
        acceptedByUserId: 'user_papa',
        isActive: false
      },
      { merge: true }
    );

    await assertFails(batch.commit());
    await assertFails(papa.doc('family_invites/ABC123').get());

    const outsider = testEnv.authenticatedContext('user_extra').firestore();
    await assertFails(
      outsider.doc('families/family_001/members/user_extra').set({
        role: 'coParent',
        displayName: 'Extra',
        invitedByUserId: 'user_mama',
        inviteCode: 'NOPE',
        joinedAt: new Date(),
        isActive: true
      })
    );
  });

  it('keeps privacy requests backend-only while allowing owners to read their request', async () => {
    const mama = testEnv.authenticatedContext('user_mama').firestore();

    await assertFails(
      mama.doc('privacy_requests/request_001').set({
        activeFamilyId: 'family_001',
        createdAt: new Date(),
        email: 'mama@example.com',
        source: 'mobile_app',
        status: 'pending',
        type: 'account_deletion',
        updatedAt: new Date(),
        userId: 'user_mama'
      })
    );

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('privacy_requests/request_001').set({
        activeFamilyId: 'family_001',
        createdAt: new Date(),
        email: 'mama@example.com',
        source: 'mobile_app',
        status: 'pending',
        type: 'account_deletion',
        updatedAt: new Date(),
        userId: 'user_mama'
      });
    });

    const outsider = testEnv.authenticatedContext('user_extra').firestore();
    await assertSucceeds(mama.doc('privacy_requests/request_001').get());
    await assertFails(outsider.doc('privacy_requests/request_001').get());
    await assertFails(mama.collection('privacy_requests').get());
  });
});

async function seedFamily(options = {}) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const batch = db.batch();

    batch.set(db.doc('families/family_001'), {
      name: 'Familia de Sofia',
      createdByUserId: 'user_mama',
      createdAt: new Date(),
      updatedAt: new Date()
    });
    batch.set(db.doc('families/family_001/members/user_mama'), {
      role: 'payer',
      displayName: 'Mama',
      invitedByUserId: null,
      joinedAt: new Date(),
      isActive: true
    });

    if (options.viewer) {
      batch.set(db.doc('families/family_001/members/user_viewer'), {
        role: 'viewer',
        displayName: 'Viewer',
        invitedByUserId: 'user_mama',
        joinedAt: new Date(),
        isActive: true
      });
    }

    if (options.essential) {
      batch.set(db.doc('families/family_001/subscriptions/current'), {
        payerUserId: 'user_mama',
        planId: 'essential_monthly',
        status: 'active',
        store: 'revenuecat',
        currentPeriodEndsAt: new Date(Date.now() + 86400000),
        entitlements: ['essential_access'],
        updatedAt: new Date()
      });
    }

    await batch.commit();
  });
}

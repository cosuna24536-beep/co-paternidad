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
    },
    storage: {
      rules: await readFile('storage.rules', 'utf8'),
      host: '127.0.0.1',
      port: 9199
    }
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.clearStorage();
});

after(async () => {
  await testEnv.cleanup();
});

describe('CoParenting MX Storage rules', () => {
  it('allows active managers to upload allowed family files', async () => {
    await seedFamily({ essential: true });
    const storage = testEnv.authenticatedContext('user_mama').storage();

    await assertSucceeds(
      storage
        .ref('families/family_001/receipts/receipt.png')
        .putString('receipt-bytes', 'raw', { contentType: 'image/png' })
    );
    await assertSucceeds(
      storage
        .ref('families/family_001/docs/sentence.pdf')
        .putString('pdf-bytes', 'raw', { contentType: 'application/pdf' })
    );
  });

  it('blocks viewers and outsiders from uploading family files', async () => {
    await seedFamily({ essential: true, viewer: true });
    const viewerStorage = testEnv.authenticatedContext('user_viewer').storage();
    const outsiderStorage = testEnv.authenticatedContext('user_extra').storage();

    await assertFails(
      viewerStorage
        .ref('families/family_001/receipts/viewer.png')
        .putString('viewer-bytes', 'raw', { contentType: 'image/png' })
    );
    await assertFails(
      outsiderStorage
        .ref('families/family_001/receipts/outsider.png')
        .putString('outsider-bytes', 'raw', { contentType: 'image/png' })
    );
  });

  it('blocks invalid folders, content types, and oversized uploads', async () => {
    await seedFamily({ essential: true });
    const storage = testEnv.authenticatedContext('user_mama').storage();

    await assertFails(
      storage
        .ref('families/family_001/private/hidden.png')
        .putString('hidden-bytes', 'raw', { contentType: 'image/png' })
    );
    await assertFails(
      storage
        .ref('families/family_001/docs/script.js')
        .putString('alert(1)', 'raw', { contentType: 'application/javascript' })
    );
    await assertFails(
      storage
        .ref('families/family_001/receipts/large.png')
        .putString('x'.repeat(10 * 1024 * 1024), 'raw', { contentType: 'image/png' })
    );
  });

  it('allows active members to read family files and blocks outsiders', async () => {
    await seedFamily({ essential: true, viewer: true });
    const managerStorage = testEnv.authenticatedContext('user_mama').storage();
    const viewerStorage = testEnv.authenticatedContext('user_viewer').storage();
    const outsiderStorage = testEnv.authenticatedContext('user_extra').storage();
    const filePath = 'families/family_001/receipts/shared.png';

    await assertSucceeds(
      managerStorage
        .ref(filePath)
        .putString('shared-bytes', 'raw', { contentType: 'image/png' })
    );
    await assertSucceeds(viewerStorage.ref(filePath).getMetadata());
    await assertFails(outsiderStorage.ref(filePath).getMetadata());
  });

  it('blocks manager uploads until the family has usable essential access', async () => {
    await seedFamily();
    const storage = testEnv.authenticatedContext('user_mama').storage();

    await assertFails(
      storage
        .ref('families/family_001/receipts/no-subscription.png')
        .putString('receipt-bytes', 'raw', { contentType: 'image/png' })
    );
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

import test from 'node:test';
import assert from 'node:assert/strict';

import {
  normalizeEntitlements,
  normalizePlanId,
  normalizeSubscriptionStatus
} from '../lib/billingNormalization.js';

test('normalizes known RevenueCat product ids to internal plan ids', () => {
  assert.equal(normalizePlanId('coparenting_essential_monthly_mx'), 'essential_monthly');
  assert.equal(normalizePlanId('plus_ia_monthly'), 'plus_ia_monthly');
});

test('rejects unknown product ids instead of storing arbitrary plan ids', () => {
  assert.equal(normalizePlanId(undefined), null);
  assert.equal(normalizePlanId('unexpected_store_product'), null);
});

test('filters and deduplicates entitlements', () => {
  assert.deepEqual(
    normalizeEntitlements(['essential_access', 'unknown', 'ai_access', 'ai_access']),
    ['essential_access', 'ai_access']
  );
  assert.deepEqual(normalizeEntitlements(null), []);
});

test('maps RevenueCat event types to safe subscription statuses', () => {
  assert.equal(normalizeSubscriptionStatus('INITIAL_PURCHASE'), 'active');
  assert.equal(normalizeSubscriptionStatus('RENEWAL'), 'active');
  assert.equal(normalizeSubscriptionStatus('BILLING_ISSUE'), 'past_due');
  assert.equal(normalizeSubscriptionStatus('EXPIRATION'), 'expired');
  assert.equal(normalizeSubscriptionStatus('CANCELLATION'), 'canceled');
  assert.equal(normalizeSubscriptionStatus('UNRECOGNIZED_EVENT'), 'none');
});

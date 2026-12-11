import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalizePaymentLink } from '../src/utils/paymentLink.js';

test('PayPal and Revolut links, however they are pasted', () => {
  assert.equal(normalizePaymentLink('paypal.me/asha'), 'https://paypal.me/asha');
  assert.equal(normalizePaymentLink(' https://www.paypal.com/paypalme/Asha.K/ '), 'https://paypal.me/Asha.K');
  assert.equal(normalizePaymentLink('https://revolut.me/asha_k'), 'https://revolut.me/asha_k');
  assert.equal(normalizePaymentLink(''), null);
  assert.equal(normalizePaymentLink(null), null);
});

test('anything else is refused', () => {
  for (const bad of ['https://evil.com/paypal.me/x', 'paypal.me/', '@asha', 'javascript:alert(1)', 'https://paypal.me/a/b']) {
    assert.throws(() => normalizePaymentLink(bad), /PayPal/, bad);
  }
});

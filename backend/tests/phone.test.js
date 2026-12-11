import { test } from 'node:test';
import assert from 'node:assert/strict';
import { phoneKey, toE164 } from '../src/utils/phone.js';

test('every old way of writing an Indian number has the same key', () => {
  for (const n of [
    '+919876543210',
    '+91 98765 43210',
    '9876543210',
    '09876543210',
    '919876543210',
    '0091 98765-43210',
  ]) {
    assert.equal(phoneKey(n), '919876543210', n);
  }
});

test('numbers from other countries keep their own country code', () => {
  assert.equal(phoneKey('+49 151 23456789'), '4915123456789');
  assert.equal(phoneKey('+1 (415) 555-0123'), '14155550123');
  assert.equal(phoneKey('+44 7911 123456'), '447911123456');
});

test('a foreign number never matches an Indian one with the same last 10 digits', () => {
  // Last 10 digits of +44 7911 123456 are 7911123456, a valid-looking
  // Indian mobile. The old match (last 10 digits) mixed these up.
  assert.notEqual(phoneKey('+447911123456'), phoneKey('7911123456'));
});

test('E.164', () => {
  assert.equal(toE164('98765 43210'), '+919876543210');
  assert.equal(toE164('+49 151 23456789'), '+4915123456789');
  assert.equal(toE164(''), '');
  assert.equal(toE164(null), '');
});

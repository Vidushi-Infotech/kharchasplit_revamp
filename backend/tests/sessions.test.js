import { test } from 'node:test';
import assert from 'node:assert/strict';
import jwt from 'jsonwebtoken';

process.env.JWT_SECRET = 'test-access';
process.env.JWT_REFRESH_SECRET = 'test-refresh';
const { generateRefreshToken, verifyRefreshToken, refreshExpiresAt, REFRESH_IDLE_DAYS } =
  await import('../src/utils/jwt.js');

test('a refresh token from before sliding sessions still works after its 30 days', () => {
  // Issued 40 days ago with the old fixed 30-day expiry.
  const old = jwt.sign(
    { userId: 'u1', type: 'refresh', iat: Math.floor(Date.now() / 1000) - 40 * 86400 },
    'test-refresh',
    { expiresIn: '30d' },
  );
  assert.equal(verifyRefreshToken(old).userId, 'u1');
});

test('new refresh tokens have no expiry of their own and are unique', () => {
  const a = generateRefreshToken('u1');
  const b = generateRefreshToken('u1');
  assert.notEqual(a, b);
  assert.equal(jwt.decode(a).exp, undefined);
  assert.equal(verifyRefreshToken(a).userId, 'u1');
});

test('forged or access tokens are still refused', () => {
  assert.throws(() => verifyRefreshToken(jwt.sign({ userId: 'u1', type: 'refresh' }, 'wrong')));
  assert.throws(() => verifyRefreshToken(jwt.sign({ userId: 'u1' }, 'test-refresh')));
});

test('using a session pushes its end a year ahead', () => {
  const now = new Date('2026-12-03T00:00:00Z');
  assert.equal(REFRESH_IDLE_DAYS, 365);
  assert.equal(refreshExpiresAt(now).toISOString(), '2027-12-03T00:00:00.000Z');
});

import { randomUUID } from 'node:crypto';
import jwt from 'jsonwebtoken';

/**
 * Generate access token
 */
const generateAccessToken = (userId) => {
  return jwt.sign(
    { userId },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );
};

/**
 * How long a session lives without being used: every refresh (the app
 * does one whenever its 7-day access token runs out) pushes the end of the
 * session this far ahead again. So nobody who keeps using the app is ever
 * signed out; only signing out, removing the session from another device,
 * or not opening the app for this long ends it. REFRESH_IDLE_DAYS overrides.
 */
const REFRESH_IDLE_DAYS = Number(process.env.REFRESH_IDLE_DAYS) || 365;

/** When a session used now ends (the refresh_tokens.expires_at to store). */
const refreshExpiresAt = (from = new Date()) =>
  new Date(from.getTime() + REFRESH_IDLE_DAYS * 86_400_000);

/**
 * Generate refresh token. It carries no expiry of its own: whether it is
 * still good is its refresh_tokens row (expires_at, slid forward on use;
 * deleted on sign-out).
 */
const generateRefreshToken = (userId) => {
  return jwt.sign(
    { userId, type: 'refresh' },
    process.env.JWT_REFRESH_SECRET,
    // Unique even for two sign-ins in the same second.
    { jwtid: randomUUID() },
  );
};

/**
 * Verify refresh token: signature and type. Its built-in expiry is
 * ignored: tokens issued before sliding sessions carry a fixed 30-day one,
 * which signed everyone out a month after signing in however much they
 * used the app. The database row decides instead.
 */
const verifyRefreshToken = (token) => {
  try {
    const decoded = jwt.verify(token, process.env.JWT_REFRESH_SECRET, { ignoreExpiration: true });
    if (decoded.type !== 'refresh') {
      throw new Error('Invalid token type');
    }
    return decoded;
  } catch (error) {
    throw error;
  }
};

export {
  generateAccessToken,
  generateRefreshToken,
  verifyRefreshToken,
  refreshExpiresAt,
  REFRESH_IDLE_DAYS,
};

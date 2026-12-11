import bcrypt from 'bcryptjs';
import { query  } from '../config/database.js';
import { cache, TTL } from '../services/cacheService.js';
import { phoneKey, toE164 } from '../utils/phone.js';

const BCRYPT_ROUNDS = 10;

class User {
  /**
   * Find user by ID (cached — 5min TTL)
   */
  static async findById(id) {
    return cache.getOrSet(`user:${id}:profile`, TTL.USER_PROFILE, async () => {
      const result = await query(
        'SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, country_code, currency_source, timezone, email_verified_at, upi_id, payment_link, created_at, updated_at FROM users WHERE id = $1 AND deleted_at IS NULL',
        [id]
      );
      return result.rows[0] || null;
    });
  }

  /**
   * Batch find users by IDs (single query instead of N separate findById calls)
   * @param {string[]} ids - Array of user IDs
   * @returns {Object} - Map of userId → user object
   */
  static async findByIds(ids) {
    if (!ids || ids.length === 0) return {};
    const unique = [...new Set(ids)];
    const placeholders = unique.map((_, i) => `$${i + 1}`).join(', ');
    const result = await query(
      `SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, created_at, updated_at
       FROM users WHERE id IN (${placeholders}) AND deleted_at IS NULL`,
      unique
    );
    const map = {};
    for (const row of result.rows) map[row.id] = row;
    return map;
  }

  /**
   * Find user by phone number
   * Matches by phone key, whatever the format (+91, 91, spaces, other countries)
   */
  static async findByPhoneNumber(phoneNumber) {
    const normalizedPhone = this.normalizePhoneForSearch(phoneNumber);

    const result = await query(
      `SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, is_placeholder, created_at, updated_at
       FROM users
       WHERE phone_key(phone_number) = $1
       AND deleted_at IS NULL`,
      [normalizedPhone]
    );
    return result.rows[0] || null;
  }

  /**
   * The key a number is matched by: the full international number as
   * digits, so +44 7911 123456 never matches the Indian 7911123456.
   * See utils/phone.js.
   */
  static normalizePhoneForSearch(phoneNumber) {
    return phoneKey(phoneNumber);
  }

  /**
   * Find users by multiple phone numbers (bulk query for performance)
   * Uses WHERE IN clause to fetch all users in a single query
   * Normalizes phone numbers to match regardless of format (+91, 91, spaces, etc.)
   */
  static async findByPhoneNumbers(phoneNumbers) {
    if (!phoneNumbers || phoneNumbers.length === 0) {
      return [];
    }

    const normalizedPhones = phoneNumbers.map(p => this.normalizePhoneForSearch(p));

    // Create placeholders for parameterized query: $1, $2, $3, etc.
    const placeholders = normalizedPhones.map((_, i) => `$${i + 1}`).join(', ');

    // phone_key() matches +91XXXXXXXXXX against XXXXXXXXXX and vice versa
    // Exclude placeholder users - they are not actually registered
    const result = await query(
      `SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, created_at, updated_at
       FROM users
       WHERE phone_key(phone_number) IN (${placeholders})
       AND (is_placeholder = FALSE OR is_placeholder IS NULL)
       AND deleted_at IS NULL`,
      normalizedPhones
    );

    return result.rows;
  }

  /**
   * Create new user
   */
  static async create(userData) {
    const { phoneNumber, name, email, profileImageBase64, preferredCurrency, passwordHash } = userData;
    const result = await query(
      `INSERT INTO users (phone_number, name, email, profile_image_base64, preferred_currency, password_hash)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, created_at`,
      [phoneNumber, name, email || null, profileImageBase64 || null, preferredCurrency || 'INR', passwordHash || null]
    );
    return result.rows[0];
  }

  /**
   * Find user by email (case-insensitive). Used for forgot-password lookup.
   */
  static async findByEmail(email) {
    if (!email) return null;
    const result = await query(
      `SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, password_hash, created_at, updated_at
         FROM users
        WHERE LOWER(email) = LOWER($1)
          AND deleted_at IS NULL
          AND (is_placeholder = FALSE OR is_placeholder IS NULL)
        LIMIT 1`,
      [email]
    );
    return result.rows[0] || null;
  }

  /**
   * Find user (including password_hash) by phone — needed for password login.
   * Kept separate from findByPhoneNumber so the hash never leaks into cached
   * profile reads.
   */
  static async findByPhoneForAuth(phoneNumber) {
    const normalizedPhone = this.normalizePhoneForSearch(phoneNumber);
    const result = await query(
      `SELECT id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, password_hash, created_at, updated_at
         FROM users
        WHERE phone_key(phone_number) = $1
          AND deleted_at IS NULL
          AND (is_placeholder = FALSE OR is_placeholder IS NULL)
        LIMIT 1`,
      [normalizedPhone]
    );
    return result.rows[0] || null;
  }

  /**
   * Hash a plaintext password.
   */
  static async hashPassword(plain) {
    return bcrypt.hash(plain, BCRYPT_ROUNDS);
  }

  /**
   * Update a user's password_hash from a plaintext password.
   */
  static async setPassword(userId, plainPassword) {
    const hash = await bcrypt.hash(plainPassword, BCRYPT_ROUNDS);
    const result = await query(
      `UPDATE users
          SET password_hash = $1, updated_at = NOW()
        WHERE id = $2 AND deleted_at IS NULL
        RETURNING id`,
      [hash, userId]
    );
    if (result.rows[0]) this.invalidateUser(userId);
    return result.rows.length > 0;
  }

  /**
   * Compare a plaintext password to a stored hash.
   */
  static async verifyPassword(plainPassword, hash) {
    if (!plainPassword || !hash) return false;
    return bcrypt.compare(plainPassword, hash);
  }

  /**
   * Invalidate all cached data for a user
   */
  static invalidateUser(id) {
    cache.del(`user:${id}:profile`);
    cache.del(`auth:user:${id}`);
  }

  /**
   * Update user
   */
  static async update(id, userData) {
    const { name, email, profileImageBase64, preferredCurrency } = userData;
    // upiId: undefined = leave as is; null = clear; string = set (already
    // validated by utils/upi.js).
    const setUpi = userData.upiId !== undefined;
    // Currency / country / time zone: already validated (userController).
    const { countryCode, currencySource, timezone } = userData;
    const setLink = userData.paymentLink !== undefined;
    const result = await query(
      `UPDATE users
       SET name = COALESCE($1, name),
           email = COALESCE($2, email),
           -- A changed address is unverified again; an unchanged one keeps
           -- its verification (Postgres evaluates SET against old values).
           email_verified_at = CASE
             WHEN $2 IS NOT NULL AND LOWER($2) IS DISTINCT FROM LOWER(email) THEN NULL
             ELSE email_verified_at
           END,
           profile_image_base64 = COALESCE($3, profile_image_base64),
           preferred_currency = COALESCE($4, preferred_currency),
           upi_id = CASE WHEN $6::boolean THEN $7 ELSE upi_id END,
           country_code = COALESCE($8, country_code),
           currency_source = COALESCE($9, currency_source),
           timezone = COALESCE($10, timezone),
           payment_link = CASE WHEN $11::boolean THEN $12 ELSE payment_link END,
           updated_at = NOW()
       WHERE id = $5 AND deleted_at IS NULL
       RETURNING id, phone_number, name, email, profile_image_base64, preferred_currency, country_code, currency_source, timezone, email_verified_at, upi_id, payment_link, updated_at`,
      [name, email, profileImageBase64, preferredCurrency, id, setUpi, setUpi ? userData.upiId : null,
        countryCode ?? null, currencySource ?? null, timezone ?? null,
        setLink, setLink ? userData.paymentLink : null]
    );
    if (result.rows[0]) this.invalidateUser(id);
    return result.rows[0] || null;
  }

  /**
   * Stamp the current email as verified. Returns the updated row.
   */
  static async markEmailVerified(id) {
    const result = await query(
      `UPDATE users SET email_verified_at = NOW(), updated_at = NOW()
        WHERE id = $1 AND deleted_at IS NULL
        RETURNING id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, updated_at`,
      [id]
    );
    if (result.rows[0]) this.invalidateUser(id);
    return result.rows[0] || null;
  }

  /**
   * Delete an account, as the privacy policy promises: the row stays so
   * shared groups keep their history (shown as "Deleted user"), but
   * everything that identifies the person goes. The phone number is
   * replaced so the same number can sign up again; sessions, devices and
   * all Personal mode data (theirs alone) are removed.
   */
  static async delete(id) {
    const result = await query(
      `UPDATE users
          SET deleted_at = NOW(),
              phone_number = 'del-' || substr(md5(id::text || clock_timestamp()::text), 1, 16),
              name = 'Deleted user',
              email = NULL,
              email_verified_at = NULL,
              profile_image_base64 = NULL,
              password_hash = NULL,
              fcm_token = NULL,
              upi_id = NULL,
              payment_link = NULL,
              updated_at = NOW()
        WHERE id = $1 AND deleted_at IS NULL
        RETURNING id`,
      [id]
    );
    if (result.rows.length === 0) return false;
    this.invalidateUser(id);
    // Each on its own, so a table a database doesn't have yet (Personal
    // mode migrations not run) can't stop the rest.
    for (const table of [
      'refresh_tokens', 'user_devices', 'user_known_devices', 'notification_prefs',
      'personal_transfers', 'personal_bills', 'personal_budgets',
      'personal_expenses', 'personal_accounts',
    ]) {
      try {
        await query(`DELETE FROM ${table} WHERE user_id = $1`, [id]);
      } catch (e) {
        if (e.code !== '42P01') throw e; // 42P01: no such table
      }
    }
    return true;
  }

  /**
   * Check if user exists
   */
  static async exists(phoneNumber) {
    const result = await query(
      'SELECT id FROM users WHERE phone_key(phone_number) = $1 AND deleted_at IS NULL',
      [phoneKey(phoneNumber)]
    );
    return result.rows.length > 0;
  }

  /**
   * Alias for findByPhoneNumber
   */
  static async findByPhone(phoneNumber) {
    return this.findByPhoneNumber(phoneNumber);
  }

  // =====================================================
  // PLACEHOLDER USER METHODS
  // =====================================================

  /**
   * Create a placeholder user for non-registered invites
   * This allows adding them to groups and expenses before they register
   * @param {Object} userData - User data
   * @returns {Object} - Created placeholder user
   */
  static async createPlaceholder(userData) {
    const { phoneNumber, name, email } = userData;

    // Check if user already exists (registered or placeholder)
    const existing = await this.findByPhoneNumber(phoneNumber);
    if (existing) {
      return existing;
    }

    try {
      const result = await query(
        `INSERT INTO users (phone_number, name, email, is_placeholder)
         VALUES ($1, $2, $3, TRUE)
         RETURNING id, phone_number, name, email, is_placeholder, created_at`,
        [toE164(phoneNumber) || phoneNumber, name, email || null]
      );
      return result.rows[0];
    } catch (err) {
      // 23505 = unique_violation. The phone_number unique constraint applies
      // to soft-deleted rows too, so a previously-deleted user with this
      // number blocks the INSERT even though findByPhoneNumber returned null
      // (it filters deleted_at IS NULL). Revive the soft-deleted row instead
      // of failing the request.
      if (err.code === '23505') {
        const normalized = this.normalizePhoneForSearch(phoneNumber);
        const revived = await query(
          `UPDATE users
              SET deleted_at = NULL,
                  is_placeholder = TRUE,
                  name = COALESCE(NULLIF($2, ''), name),
                  email = COALESCE($3, email),
                  updated_at = NOW()
            WHERE phone_key(phone_number) = $1
            RETURNING id, phone_number, name, email, is_placeholder, created_at`,
          [normalized, name, email || null]
        );
        if (revived.rows.length > 0) return revived.rows[0];
      }
      throw err;
    }
  }

  /**
   * Find placeholder user by phone number
   * @param {string} phoneNumber - Phone number
   * @returns {Object|null} - Placeholder user or null
   */
  static async findPlaceholderByPhone(phoneNumber) {
    const normalizedPhone = this.normalizePhoneForSearch(phoneNumber);

    const result = await query(
      `SELECT id, phone_number, name, email, is_placeholder, created_at, updated_at
       FROM users
       WHERE phone_key(phone_number) = $1
       AND is_placeholder = TRUE
       AND deleted_at IS NULL`,
      [normalizedPhone]
    );
    return result.rows[0] || null;
  }

  /**
   * Convert placeholder user to real user (when they register)
   * @param {string} phoneNumber - Phone number to find placeholder
   * @param {Object} userData - New user data
   * @returns {Object|null} - Updated user or null if no placeholder found
   */
  static async convertPlaceholderToReal(phoneNumber, userData) {
    const normalizedPhone = this.normalizePhoneForSearch(phoneNumber);
    const { name, email, passwordHash } = userData;

    const result = await query(
      `UPDATE users
       SET name = COALESCE($2, name),
           email = COALESCE($3, email),
           password_hash = COALESCE($4, password_hash),
           is_placeholder = FALSE,
           updated_at = NOW()
       WHERE phone_key(phone_number) = $1
       AND is_placeholder = TRUE
       AND deleted_at IS NULL
       RETURNING id, phone_number, name, email, profile_image_base64, preferred_currency, email_verified_at, is_placeholder, created_at, updated_at`,
      [normalizedPhone, name, email, passwordHash || null]
    );
    return result.rows[0] || null;
  }

  /**
   * Check if a phone number has a placeholder user
   * @param {string} phoneNumber - Phone number
   * @returns {boolean}
   */
  static async hasPlaceholder(phoneNumber) {
    const placeholder = await this.findPlaceholderByPhone(phoneNumber);
    return !!placeholder;
  }
}

export default User;

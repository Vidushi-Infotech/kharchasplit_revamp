/**
 * Phone numbers from any country.
 *
 * New app versions send every number in E.164 ("+4915123456789",
 * "+919876543210"). Older rows and older apps still have bare Indian
 * numbers ("9876543210", "09876543210", "919876543210"), so a number
 * is matched by its key: the full international number as digits, where
 * a number without a country code is taken to be Indian.
 *
 * Keep phoneKey() and the SQL function phone_key() (initDatabase.js,
 * migration 030) giving the same answer.
 */

/** The full international number as digits, e.g. "919876543210". */
export function phoneKey(raw) {
  if (raw === null || raw === undefined) return '';
  const s = String(raw).trim();
  const digits = s.replace(/\D/g, '');
  if (s.startsWith('+')) return digits;
  if (digits.startsWith('00')) return digits.slice(2);
  if (digits.length === 10) return `91${digits}`;
  if (digits.length === 11 && digits.startsWith('0')) return `91${digits.slice(1)}`;
  return digits;
}

/** The number in E.164 ("+919876543210"), or '' when there are no digits. */
export function toE164(raw) {
  const key = phoneKey(raw);
  return key ? `+${key}` : '';
}

/** Same rules as phoneKey(), for SQL. IMMUTABLE so it can be indexed. */
export const PHONE_KEY_SQL = `
CREATE OR REPLACE FUNCTION phone_key(p text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE
    WHEN btrim(p) LIKE '+%' THEN d
    WHEN d LIKE '00%' THEN substr(d, 3)
    WHEN length(d) = 10 THEN '91' || d
    WHEN length(d) = 11 AND d LIKE '0%' THEN '91' || substr(d, 2)
    ELSE d
  END
  FROM (SELECT regexp_replace(p, '[^0-9]', '', 'g') AS d) AS x
$$`;

-- 030: Phone numbers from any country (Nov 2026)
--
-- Numbers used to be matched by their last 10 digits, which only works
-- for India: +44 7911 123456 matched the Indian 7911123456. Now they are
-- matched by phone_key(): the full international number as digits, with a
-- number that has no country code taken to be Indian (old rows and old
-- apps). Same rules as phoneKey() in src/utils/phone.js.
--
-- The server also runs this on start (initDatabase.js). Stored numbers are
-- not changed. Idempotent.

BEGIN;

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
$$;

CREATE INDEX IF NOT EXISTS idx_users_phone_key ON users(phone_key(phone_number));
CREATE INDEX IF NOT EXISTS idx_pending_invites_phone_key ON pending_group_invites(phone_key(phone_number));
DROP INDEX IF EXISTS idx_users_phone_normalized;

COMMIT;

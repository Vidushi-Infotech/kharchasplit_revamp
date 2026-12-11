-- 031: Multi-currency foundation (Nov 2026)
--
-- * users.country_code / currency_source / timezone: the user's country
--   (for their home currency), whether they picked the currency themselves
--   ('manual') or it was set for them ('auto' from their country, or the
--   'default'), and their time zone (reminders, weekly summary).
-- * personal_budgets / personal_accounts / personal_bills.currency: NULL
--   means the user's home currency (users.preferred_currency).
-- * users.payment_link: a PayPal.me / Revolut.me link, shown to people who
--   owe the user in a group that isn't in rupees.
-- * fx_rates.source: where a rate came from ('ecb' or 'currency-api').
-- * Payments saved with a currency symbol ("₹") get their group's code.
-- * Currency defaults: some tables were created with 'USD' (migration 001)
--   and some with 'INR' (initDatabase.js); all are 'INR' now.
--
-- The server also adds the columns on start (initDatabase.js). Idempotent.

BEGIN;

ALTER TABLE users ADD COLUMN IF NOT EXISTS country_code VARCHAR(2);
ALTER TABLE users ADD COLUMN IF NOT EXISTS currency_source VARCHAR(10) NOT NULL DEFAULT 'default';
ALTER TABLE users ADD COLUMN IF NOT EXISTS timezone VARCHAR(40);
-- PayPal.me / Revolut.me link, to be paid outside India (no UPI there).
ALTER TABLE users ADD COLUMN IF NOT EXISTS payment_link VARCHAR(200);

ALTER TABLE personal_budgets ADD COLUMN IF NOT EXISTS currency VARCHAR(10);
ALTER TABLE personal_accounts ADD COLUMN IF NOT EXISTS currency VARCHAR(10);
ALTER TABLE personal_bills ADD COLUMN IF NOT EXISTS currency VARCHAR(10);

ALTER TABLE fx_rates ADD COLUMN IF NOT EXISTS source VARCHAR(20);

-- Payments recorded with the symbol the app showed ("₹", "£") instead of
-- the code: give them their group's code, like every other amount.
UPDATE settlements s
   SET currency = COALESCE(g.currency, 'INR')
  FROM groups g
 WHERE g.id = s.group_id
   AND s.currency !~ '^[A-Z]{3}$';

ALTER TABLE expenses ALTER COLUMN currency SET DEFAULT 'INR';
ALTER TABLE settlements ALTER COLUMN currency SET DEFAULT 'INR';
ALTER TABLE personal_expenses ALTER COLUMN currency SET DEFAULT 'INR';

COMMIT;

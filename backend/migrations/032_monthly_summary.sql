-- 032: Monthly summary email with an Excel attachment (Dec 2026)
--
-- * notification_prefs.monthly_summary: the "Monthly summary" toggle. On by
--   default: on the 1st of each month every verified user gets last month's
--   breakdown by email, with the details as an .xlsx file.
-- * email_outbox.attachments: files sent with a queued email, as JSON
--   [{ filename, contentType, content (base64) }].
--
-- The server also adds the columns on start (initDatabase.js). Idempotent.

BEGIN;

ALTER TABLE notification_prefs ADD COLUMN IF NOT EXISTS monthly_summary BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE email_outbox ADD COLUMN IF NOT EXISTS attachments JSONB;

COMMIT;

-- Verify:
--   SELECT monthly_summary, COUNT(*) FROM notification_prefs GROUP BY 1;

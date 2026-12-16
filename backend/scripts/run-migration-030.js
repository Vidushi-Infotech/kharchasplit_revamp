/**
 * Apply migrations/030_phone_key.sql: phone numbers from any country are
 * matched by phone_key() (full international number) instead of the last
 * 10 digits. Stored numbers are not changed.
 *
 *   cd /var/www/websites/kharchasplit/api/public_html
 *   node scripts/run-migration-030.js [--user=<owner> --password='<pwd>']
 */
import { runMigration } from './lib/runMigration.js';

await runMigration({
  num: '030',
  file: '030_phone_key.sql',
  title: 'phone numbers from any country',
  checks: [
    { label: "phone_key('9876543210') = '919876543210'", sql: "SELECT phone_key('9876543210') = '919876543210' AS ok" },
    { label: "phone_key('+44 7911 123456') = '447911123456'", sql: "SELECT phone_key('+44 7911 123456') = '447911123456' AS ok" },
    { label: 'index idx_users_phone_key', sql: "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'idx_users_phone_key') AS ok" },
    { label: 'index idx_pending_invites_phone_key', sql: "SELECT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'idx_pending_invites_phone_key') AS ok" },
  ],
});

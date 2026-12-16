/**
 * Apply migrations/032_monthly_summary.sql: the "Monthly summary" toggle
 * (notification_prefs.monthly_summary, on by default) and attachments on
 * queued emails (the summary's .xlsx).
 *
 *   cd /var/www/websites/kharchasplit/api/public_html
 *   node scripts/run-migration-032.js [--user=<owner> --password='<pwd>']
 */
import { runMigration, column } from './lib/runMigration.js';

await runMigration({
  num: '032',
  file: '032_monthly_summary.sql',
  title: 'monthly summary email',
  checks: [
    column('notification_prefs', 'monthly_summary'),
    column('email_outbox', 'attachments'),
  ],
});

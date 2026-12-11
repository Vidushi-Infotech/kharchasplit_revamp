/**
 * Send (or preview) the monthly summary email by hand.
 *
 *   node scripts/send-monthly-summary.js --dry-run            # nothing sent, logs who would get it
 *   node scripts/send-monthly-summary.js --user <uuid>        # one user only
 *   node scripts/send-monthly-summary.js --today 2026-12-01   # month before this date
 *   node scripts/send-monthly-summary.js --xlsx out.xlsx --user <uuid>  # write the Excel file, send nothing
 *
 * The 1st-of-the-month job does the same; a mail already sent for that user
 * and month is not sent again.
 */
import 'dotenv/config';
import { writeFile } from 'node:fs/promises';
import { query } from '../src/config/database.js';
import { runMonthlySummaries, buildMonthlySummary, previousMonth } from '../src/jobs/monthlySummaryJob.js';

const args = process.argv.slice(2);
const opt = (name) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : undefined;
};
const today = opt('--today');
const userId = opt('--user');
const xlsx = opt('--xlsx');

if (xlsx) {
  if (!userId) throw new Error('--xlsx needs --user');
  const { rows: [u] } = await query(
    `SELECT id, name, COALESCE(NULLIF(preferred_currency, ''), 'INR') AS home FROM users WHERE id = $1`,
    [userId],
  );
  const digest = await buildMonthlySummary(u, previousMonth(today));
  if (!digest) {
    console.log('Nothing to report for that month.');
  } else {
    await writeFile(xlsx, digest.attachments[0].content);
    console.log(`Wrote ${xlsx}`, digest.stats);
  }
} else {
  console.log(await runMonthlySummaries({
    dryRun: args.includes('--dry-run'),
    ...(today ? { today } : {}),
    ...(userId ? { userIds: [userId] } : {}),
  }));
}
// The email outbox sends in the background; give it a moment.
setTimeout(() => process.exit(0), 3000);

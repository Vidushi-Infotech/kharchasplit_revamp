import { query } from '../config/database.js';
import GroupService from '../services/groupService.js';
import { NotificationService } from '../services/notificationService.js';
import { getUserReport } from '../services/reportsService.js';
import { buildMonthlyWorkbook } from '../services/monthlyReportWorkbook.js';
import { formatMoney } from '../utils/currency.js';
import { todayIST } from '../utils/recurrence.js';
import { logger } from '../utils/logger.js';
import { startDailyJob, envInt } from './scheduler.js';

/**
 * Monthly summary email, on by default (notification_prefs.monthly_summary;
 * no prefs row counts as on).
 *
 * On the 1st of each month at MONTHLY_SUMMARY_HOUR (IST), every verified
 * user gets last month's breakdown: their share of group expenses against
 * the month before, by category and group, the biggest expenses, payments
 * and the balances still open, in their home currency. The full detail
 * (every expense, payment and day) is attached as an .xlsx file.
 *
 * Users with no expenses, payments or open balances are skipped. One mail
 * per user per month (dedupe key), so a restart can't send it twice.
 *
 * Env (all optional):
 *   MONTHLY_SUMMARY=false       disable
 *   MONTHLY_SUMMARY_HOUR=9
 */

/** Opted-in users with a verified email. */
async function findSubscribers() {
  const { rows } = await query(
    `SELECT u.id, u.name, COALESCE(NULLIF(u.preferred_currency, ''), 'INR') AS home
       FROM users u
       LEFT JOIN notification_prefs p ON p.user_id = u.id
      WHERE u.deleted_at IS NULL
        AND COALESCE(u.is_placeholder, FALSE) = FALSE
        AND u.email_verified_at IS NOT NULL
        AND u.email LIKE '%@%'
        AND COALESCE(p.email_enabled, TRUE)
        AND COALESCE(p.monthly_summary, TRUE)`,
  );
  return rows;
}

/** The month before `today` ('YYYY-MM-DD'): its last day, key and label. */
export function previousMonth(today = todayIST()) {
  const [y, m] = today.split('-').map(Number);
  const last = new Date(Date.UTC(y, m - 1, 0)); // day 0 = last day of the month before
  const lastDay = last.toISOString().slice(0, 10);
  return {
    lastDay,
    key: lastDay.slice(0, 7),
    label: last.toLocaleDateString('en-GB', { month: 'long', year: 'numeric', timeZone: 'UTC' }),
  };
}

/** Payments the user made or received in [start, end), with names. */
async function monthPayments(userId, start, end) {
  const { rows } = await query(
    `SELECT to_char(COALESCE(s.confirmed_at, s.settled_at, s.created_at), 'YYYY-MM-DD') AS date,
            g.name AS group_name, COALESCE(g.currency, 'INR') AS currency, s.amount, s.method, s.notes,
            CASE WHEN s.from_user_id = $1 THEN 'out' ELSE 'in' END AS direction,
            COALESCE(NULLIF(TRIM(fu.name), ''), fm.name, 'Someone') AS from_name,
            COALESCE(NULLIF(TRIM(tu.name), ''), tm.name, 'Someone') AS to_name
       FROM settlements s
       JOIN groups g ON g.id = s.group_id AND g.deleted_at IS NULL
       LEFT JOIN users fu ON fu.id = s.from_user_id
       LEFT JOIN users tu ON tu.id = s.to_user_id
       LEFT JOIN group_members fm ON fm.group_id = s.group_id AND fm.user_id = s.from_user_id
       LEFT JOIN group_members tm ON tm.group_id = s.group_id AND tm.user_id = s.to_user_id
      WHERE s.deleted_at IS NULL AND s.status = 'paid'
        AND $1 IN (s.from_user_id, s.to_user_id)
        AND COALESCE(s.notes, '') NOT LIKE 'Written off%'
        AND COALESCE(s.confirmed_at, s.settled_at, s.created_at) >= $2::date
        AND COALESCE(s.confirmed_at, s.settled_at, s.created_at) < $3::date
      ORDER BY 1`,
    [userId, start, end],
  );
  return rows.map((r) => ({
    date: r.date, groupName: r.group_name, currency: r.currency, amount: r.amount,
    method: r.method, notes: r.notes, direction: r.direction,
    fromName: r.direction === 'out' ? 'You' : r.from_name,
    toName: r.direction === 'in' ? 'You' : r.to_name,
  }));
}

/**
 * One user's summary: the email's figures and the workbook, or null when
 * there is nothing to say.
 */
export async function buildMonthlySummary(user, month) {
  const [report, payments, debts] = await Promise.all([
    getUserReport(user.id, 'month', user.home, month.lastDay, { withRows: true }),
    monthPayments(user.id, `${month.key}-01`, nextDay(month.lastDay)),
    GroupService.getOpenPairwiseDebts({ userId: user.id, includeArchived: true }),
  ]);
  const balances = debts
    .sort((a, b) => b.amount - a.amount)
    .map((d) => (d.debtorId === user.id
      ? { label: `You owe ${d.creditorName}`, groupName: d.groupName, amount: d.amount, currency: d.currency, youOwe: true }
      : { label: `${d.debtorName} owes you`, groupName: d.groupName, amount: d.amount, currency: d.currency, youOwe: false }));

  const s = report.summary;
  if (s.expenseCount === 0 && payments.length === 0 && balances.length === 0) return null;

  const money = (v) => formatMoney(v, report.currency);
  const change = s.changePercent == null || s.prevSpent <= 0
    ? ''
    : `${Math.abs(s.changePercent)}% ${s.changePercent >= 0 ? 'more' : 'less'} than the month before (${money(s.prevSpent)})`;
  const stats = [];
  if (s.expenseCount > 0) {
    stats.push(['Expenses you were on', String(s.expenseCount)]);
    stats.push(['You paid for expenses', money(s.paid)]);
    if (s.coveredForOthers > 0) stats.push(['Covered for others', money(s.coveredForOthers)]);
    stats.push(['Average per day', money(s.avgPerDay)]);
  }
  if (report.settlements.paid > 0) stats.push(['Payments you made', money(report.settlements.paid)]);
  if (report.settlements.received > 0) stats.push(['Payments you received', money(report.settlements.received)]);

  const workbook = await buildMonthlyWorkbook({
    monthLabel: month.label, userName: user.name, report, payments, balances,
  });

  return {
    monthLabel: month.label,
    currency: report.currency,
    approx: report.approx,
    spentText: s.expenseCount > 0 ? money(s.spent) : '',
    changeText: change,
    stats,
    categories: report.categories.slice(0, 6).map((c) => [`${titleCase(c.category)} (${c.percent}%)`, money(c.amount)]),
    groups: report.groups.slice(0, 5).map((g) => [g.name, money(g.spent)]),
    topExpenses: report.topExpenses.slice(0, 5).map((e) => [`${e.description} · ${e.groupName}`, money(e.amount)]),
    balances: balances.slice(0, 10).map((b) => [`${b.label} · ${b.groupName}`, formatMoney(b.amount, b.currency)]),
    hasFile: true,
    attachments: [{
      filename: `KharchaSplit-${month.key}.xlsx`,
      contentType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      content: workbook,
    }],
  };
}

/** Run once for the month before `today`. Returns a summary. */
export async function runMonthlySummaries({ dryRun = false, today = todayIST(), userIds = null } = {}) {
  const month = previousMonth(today);
  let users = await findSubscribers();
  if (userIds) users = users.filter((u) => userIds.includes(u.id));
  const summary = { month: month.key, subscribers: users.length, sent: 0, skipped: 0, failed: 0, dryRun };

  for (const user of users) {
    try {
      const digest = await buildMonthlySummary(user, month);
      if (!digest) {
        summary.skipped++;
        continue;
      }
      if (dryRun) {
        logger.info({ userId: user.id, stats: digest.stats }, '[monthlySummary] dry run');
        continue;
      }
      await NotificationService.sendToUser(user.id, 'MONTHLY_SUMMARY', { monthLabel: month.label }, {
        dedupeId: `month-${month.key}`,
        emailContext: { [user.id]: digest },
      });
      summary.sent++;
    } catch (err) {
      summary.failed++;
      logger.warn({ err, userId: user.id }, '[monthlySummary] failed');
    }
  }
  logger.info(summary, '[monthlySummary] run complete');
  return summary;
}

export function startMonthlySummaryScheduler() {
  return startDailyJob({
    name: 'monthlySummary',
    disableEnv: 'MONTHLY_SUMMARY',
    hour: envInt('MONTHLY_SUMMARY_HOUR', 9, 0, 23),
    monthDay: 1,
    run: () => runMonthlySummaries(),
  });
}

const titleCase = (s) => String(s || 'other').replace(/(^|[_\s-])(\w)/g, (_, sep, c) => `${sep ? ' ' : ''}${c.toUpperCase()}`);

function nextDay(ymd) {
  const d = new Date(`${ymd}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10);
}

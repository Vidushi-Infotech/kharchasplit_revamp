import { query } from '../config/database.js';
import { todayIST } from '../utils/recurrence.js';
import { buildReport, reportWindows } from '../utils/reportMath.js';
import { getRate } from './fxService.js';
import { logger } from '../utils/logger.js';

/**
 * The caller's Reports for a period (month / quarter / year): their share
 * and payments on expenses in groups they belong to, compared with the
 * period before, in their home currency. Figures: utils/reportMath.js.
 * `withRows` adds `rows`: the period's expenses with their rate to home.
 */
export async function getUserReport(userId, period, home, today = todayIST(), { withRows = false } = {}) {
  const win = reportWindows(period, today);

  // Every expense the caller is on (owes a share of or paid for), this
  // period and the one before. Payers: expense_payers, or paid_by for
  // expenses saved before multi-payer (same rule as services/ledger.js).
  const { rows: expenses } = await query(
    `SELECT e.id, e.description,
            LOWER(COALESCE(NULLIF(e.category, ''), 'other')) AS category,
            to_char(e.expense_date, 'YYYY-MM-DD') AS day,
            e.group_id, g.name AS group_name, g.kind AS group_kind,
            COALESCE(g.currency, 'INR') AS currency, e.amount,
            COALESCE(s.share, 0) AS share, COALESCE(p.paid, 0) AS paid
       FROM expenses e
       JOIN groups g ON g.id = e.group_id AND g.deleted_at IS NULL
       JOIN group_members gm ON gm.group_id = e.group_id AND gm.user_id = $1
                            AND gm.deleted_at IS NULL
       LEFT JOIN LATERAL (
         SELECT SUM(es.amount) AS share FROM expense_splits es
          WHERE es.expense_id = e.id AND es.user_id = $1 AND es.deleted_at IS NULL
       ) s ON TRUE
       LEFT JOIN LATERAL (
         SELECT CASE
                  WHEN EXISTS (SELECT 1 FROM expense_payers q WHERE q.expense_id = e.id)
                    THEN (SELECT SUM(ep.amount) FROM expense_payers ep
                           WHERE ep.expense_id = e.id AND ep.user_id = $1)
                  WHEN e.paid_by = $1 THEN e.amount
                END AS paid
       ) p ON TRUE
      WHERE e.deleted_at IS NULL
        AND e.expense_date >= $2::date AND e.expense_date < $3::date
        AND (COALESCE(s.share, 0) > 0 OR COALESCE(p.paid, 0) > 0)`,
    [userId, win.prevStart, win.end],
  );

  const curIds = expenses.filter((e) => e.day >= win.start).map((e) => e.id);
  const people = curIds.length === 0 ? [] : (await query(
    `SELECT es.expense_id, es.user_id, SUM(es.amount) AS share,
            COALESCE(NULLIF(TRIM(u.name), ''), MAX(gm.name), 'Former member') AS name
       FROM expense_splits es
       JOIN expenses e ON e.id = es.expense_id
       LEFT JOIN users u ON u.id = es.user_id
       LEFT JOIN group_members gm ON gm.group_id = e.group_id AND gm.user_id = es.user_id
      WHERE es.expense_id = ANY($1::uuid[]) AND es.user_id <> $2 AND es.deleted_at IS NULL
      GROUP BY es.expense_id, es.user_id, u.name`,
    [curIds, userId],
  )).rows;

  // Payments the caller made / received this period ('paid' only, as the
  // ledger counts them).
  const { rows: settlements } = await query(
    `SELECT COALESCE(g.currency, 'INR') AS currency, s.amount,
            CASE WHEN s.from_user_id = $1 THEN 'out' ELSE 'in' END AS direction
       FROM settlements s
       JOIN groups g ON g.id = s.group_id AND g.deleted_at IS NULL
      WHERE s.deleted_at IS NULL AND s.status = 'paid'
        AND ($1 IN (s.from_user_id, s.to_user_id))
        AND COALESCE(s.confirmed_at, s.settled_at, s.created_at) >= $2::date
        AND COALESCE(s.confirmed_at, s.settled_at, s.created_at) < $3::date`,
    [userId, win.start, win.end],
  );

  const rates = new Map([[home, 1]]);
  const codes = new Set([...expenses, ...settlements].map((r) => r.currency));
  for (const code of codes) {
    if (rates.has(code)) continue;
    try {
      rates.set(code, (await getRate(code, home, today)).rate);
    } catch (e) {
      logger.warn({ err: e.message, code, home }, '[reports] no rate');
      rates.set(code, null);
    }
  }

  const rate = (c) => rates.get(c) ?? null;
  return {
    period: win.period,
    currency: home,
    window: { start: win.start, end: win.end, prevStart: win.prevStart, bucket: win.bucket },
    ...buildReport({ expenses, people, settlements, win, today, rate }),
    // Every expense of the period, oldest first, for the monthly Excel.
    ...(withRows ? {
      rows: expenses
        .filter((e) => e.day >= win.start)
        .sort((a, b) => a.day.localeCompare(b.day))
        .map((e) => ({ ...e, rate: rate(e.currency) })),
    } : {}),
  };
}

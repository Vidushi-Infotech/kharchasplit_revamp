import { query } from '../config/database.js';
import { todayIST } from '../utils/recurrence.js';
import { getRate } from './fxService.js';
import { fromPaise, toPaise } from './ledger.js';
import { logger } from '../utils/logger.js';

/**
 * "You're owed / you owe" across groups in different currencies.
 *
 * Amounts in different currencies can't be added as they are (₹500 + €20
 * is not 520 of anything). Each pair debt is added up per currency, then
 * every currency is converted to the user's home currency at today's rate.
 * `approx` says a conversion went into the totals; a currency without a
 * rate is left out of them (`incomplete`) but still listed in `byCurrency`.
 *
 * @param {Array<{group_id, net}>} rows   pair nets (userPairNets)
 * @param {string} home                    the user's home currency
 * @param {(from, to) => Promise<number>} [rateOf]  for tests
 */
export async function homeTotals(rows, home, rateOf = todaysRate) {
  const groupIds = [...new Set(rows.map((r) => r.group_id))];
  const currencyOf = new Map();
  if (groupIds.length > 0) {
    const { rows: gs } = await query(
      'SELECT id, currency FROM groups WHERE id = ANY($1::uuid[])',
      [groupIds],
    );
    for (const g of gs) currencyOf.set(g.id, g.currency || 'INR');
  }
  return totalsByCurrency(rows, (id) => currencyOf.get(id) || 'INR', home, rateOf);
}

async function todaysRate(from, to) {
  return (await getRate(from, to, todayIST())).rate;
}

/** [homeTotals] without the database (group → currency given). */
export async function totalsByCurrency(rows, currencyOfGroup, home, rateOf) {
  const per = new Map(); // currency → { owed, owe } in cents
  for (const r of rows) {
    const code = currencyOfGroup(r.group_id);
    const t = per.get(code) ?? { owed: 0, owe: 0 };
    const p = toPaise(r.net);
    if (p > 0) t.owed += p;
    else t.owe -= p;
    per.set(code, t);
  }

  let owed = 0;
  let owe = 0;
  let approx = false;
  let incomplete = false;
  const byCurrency = [];
  for (const [code, t] of per) {
    byCurrency.push({
      currency: code,
      youAreOwed: Number(fromPaise(t.owed)),
      youOwe: Number(fromPaise(t.owe)),
    });
    let rate = 1;
    if (code !== home) {
      try {
        rate = await rateOf(code, home);
        approx = true;
      } catch (e) {
        logger.warn({ err: e.message, code, home }, '[homeTotals] no rate');
        incomplete = true;
        continue;
      }
    }
    owed += Math.round(t.owed * rate);
    owe += Math.round(t.owe * rate);
  }
  byCurrency.sort((a, b) => (a.currency === home ? -1 : b.currency === home ? 1 : 0));
  return {
    currency: home,
    you_are_owed: fromPaise(owed),
    you_owe: fromPaise(owe),
    total: fromPaise(owed - owe),
    approx,
    incomplete,
    byCurrency,
  };
}

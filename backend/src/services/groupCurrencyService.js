import { query, transaction } from '../config/database.js';
import { convertParts, convertTotal } from '../utils/fxConvert.js';
import { todayIST } from '../utils/recurrence.js';
import { getRate } from './fxService.js';

/**
 * Changing a group's currency.
 *
 * Every amount in a group is in its currency, so once there are expenses
 * or payments the currency can't just be re-labelled (₹500 would become
 * €500). The admin either keeps it, or converts everything at today's rate:
 * each expense (total once, then its split shares and payers by largest
 * remainder so they still add up exactly), each payment and each recurring
 * template. Balances stay consistent because every expense still adds up.
 * A converted expense remembers what it was in (original_amount /
 * original_currency / fx_rate), like one entered in another currency.
 */

/** Whether the group has any expense or payment yet. */
export async function groupHasMoney(groupId) {
  const { rows } = await query(
    `SELECT EXISTS (SELECT 1 FROM expenses
                     WHERE group_id = $1 AND deleted_at IS NULL AND is_deleted IS NOT TRUE)
         OR EXISTS (SELECT 1 FROM settlements
                     WHERE group_id = $1 AND deleted_at IS NULL) AS has`,
    [groupId],
  );
  return rows[0].has === true;
}

const round2 = (v) => Number((Math.round(Number(v) * 100) / 100).toFixed(2));

/** A list of {amount} converted so it adds up to `total`. */
function convertList(parts, rate, total) {
  if (!Array.isArray(parts) || parts.length === 0) return parts;
  const out = convertParts(parts.map((p) => ({ amount: p?.amount ?? 0 })), rate, total);
  return parts.map((p, i) => ({ ...p, amount: Number(out[i]) }));
}

/** A recurring rule's template, in the new currency. */
export function convertTemplate(template, rate, to) {
  if (!template || template.amount === undefined) return template;
  const total = convertTotal(template.amount, rate);
  return {
    ...template,
    amount: total,
    currency: to,
    payers: convertList(template.payers, rate, total),
    participants: convertList(template.participants, rate, total),
    splitMeta: convertSplitMeta(template.splitMeta, rate),
  };
}

/** "By adjustment" amounts, in the new currency (to the cent). */
export function convertSplitMeta(meta, rate) {
  if (!meta?.adjustments) return meta;
  return {
    ...meta,
    adjustments: Object.fromEntries(
      Object.entries(meta.adjustments).map(([k, v]) => [k, round2(Number(v) * rate)]),
    ),
  };
}

/**
 * Converts every amount in the group from `from` to `to` at today's rate
 * and sets the group's currency. @returns {{rate, date, expenses, payments}}
 * @throws FxUnavailableError when there is no rate.
 */
export async function convertGroupCurrency(groupId, from, to) {
  const date = todayIST();
  const { rate } = await getRate(from, to, date);
  return transaction(async (client) => {
    const exps = await client.query(
      `SELECT id, amount, original_amount, original_currency, fx_rate, split_meta
         FROM expenses
        WHERE group_id = $1 AND deleted_at IS NULL AND is_deleted IS NOT TRUE
        FOR UPDATE`,
      [groupId],
    );
    for (const e of exps.rows) {
      const total = convertTotal(e.amount, rate);
      const splits = await client.query(
        `SELECT id, amount FROM expense_splits
          WHERE expense_id = $1 AND deleted_at IS NULL ORDER BY id`,
        [e.id],
      );
      const splitAmounts = convertParts(splits.rows, rate, total);
      for (let i = 0; i < splits.rows.length; i++) {
        await client.query('UPDATE expense_splits SET amount = $2 WHERE id = $1',
          [splits.rows[i].id, splitAmounts[i]]);
      }
      const payers = await client.query(
        'SELECT user_id, amount FROM expense_payers WHERE expense_id = $1 ORDER BY user_id',
        [e.id],
      );
      const payerAmounts = convertParts(payers.rows, rate, total);
      for (let i = 0; i < payers.rows.length; i++) {
        await client.query(
          'UPDATE expense_payers SET amount = $3 WHERE expense_id = $1 AND user_id = $2',
          [e.id, payers.rows[i].user_id, payerAmounts[i]]);
      }
      // Entered in a third currency: keep that, with the combined rate.
      // Otherwise it was entered in the old group currency.
      const wasForeign = e.original_currency != null && e.original_amount != null;
      await client.query(
        `UPDATE expenses
            SET amount = $2, currency = $3,
                original_amount = $4, original_currency = $5,
                fx_rate = $6, fx_date = $7, split_meta = $8, updated_at = NOW()
          WHERE id = $1`,
        [e.id, total, to,
          wasForeign ? e.original_amount : e.amount,
          wasForeign ? e.original_currency : from,
          wasForeign ? Number(e.fx_rate) * rate : rate,
          date,
          e.split_meta ? JSON.stringify(convertSplitMeta(e.split_meta, rate)) : null],
      );
    }

    const pays = await client.query(
      `SELECT id, amount FROM settlements
        WHERE group_id = $1 AND deleted_at IS NULL FOR UPDATE`,
      [groupId],
    );
    for (const p of pays.rows) {
      await client.query('UPDATE settlements SET amount = $2, currency = $3 WHERE id = $1',
        [p.id, convertTotal(p.amount, rate), to]);
    }

    const rules = await client.query(
      'SELECT id, template FROM recurring_rules WHERE group_id = $1 AND deleted_at IS NULL FOR UPDATE',
      [groupId],
    );
    for (const r of rules.rows) {
      await client.query('UPDATE recurring_rules SET template = $2, updated_at = NOW() WHERE id = $1',
        [r.id, JSON.stringify(convertTemplate(r.template, rate, to))]);
    }

    await client.query('UPDATE groups SET currency = $2, updated_at = NOW() WHERE id = $1',
      [groupId, to]);
    return { rate, date, expenses: exps.rows.length, payments: pays.rows.length };
  });
}

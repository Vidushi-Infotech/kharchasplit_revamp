import { query } from '../config/database.js';
import { logger } from '../utils/logger.js';
import { convertParts, convertTotal } from '../utils/fxConvert.js';
import { checkTotals, parsePayers } from '../utils/expenseInput.js';
import { todayIST, toDateOnly } from '../utils/recurrence.js';
import { isEcbCurrency, isSupportedCurrency } from '../utils/currencies.js';

/**
 * Exchange rates for expenses entered in another currency.
 *
 * Sources, in order (no API keys):
 *  1. Frankfurter: European Central Bank reference rates, for the 30
 *     currencies ECB publishes. For a weekend/holiday it returns the
 *     previous working day's rate, which is what's stored for that date.
 *  2. currency-api (github.com/fawazahmed0/exchange-api, public domain):
 *     daily rates for every currency, incl. the 8 ECB skips (ALL, BAM,
 *     BYN, MDL, MKD, RSD, RUB, UAH); also the fallback when ECB is down.
 *     Two mirrors (jsDelivr, Cloudflare).
 * A date's rate is fetched once and kept in fx_rates (with its source); an
 * expense stores the rate it was converted with, so old expenses are never
 * recalculated when rates move.
 */
const ECB_URL = process.env.FX_API_URL || 'https://api.frankfurter.dev/v1';
const CURRENCY_API_URLS = [
  (day, from) => `https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@${day}/v1/currencies/${from}.json`,
  (day, from) => `https://${day}.currency-api.pages.dev/v1/currencies/${from}.json`,
];
const TIMEOUT_MS = 5000;

export class FxUnavailableError extends Error {
  constructor(message) {
    super(message);
    this.status = 503;
    this.code = 'FX_UNAVAILABLE';
  }
}

async function getJson(url) {
  const res = await fetch(url, { signal: AbortSignal.timeout(TIMEOUT_MS) });
  if (res.status === 404 || res.status === 422) return null;
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/** 'YYYY-MM-DD' of the day before. */
const dayBefore = (day) =>
  new Date(Date.parse(`${day}T00:00:00Z`) - 86400000).toISOString().slice(0, 10);

const validRate = (r) => (Number.isFinite(r) && r > 0 ? r : null);

async function fromEcb(from, to, date) {
  const body = await getJson(`${ECB_URL}/${date}?from=${from}&to=${to}`);
  return validRate(Number(body?.rates?.[to]));
}

async function fromCurrencyApi(from, to, date) {
  // A day's file appears some hours into the day; until then use the
  // newest one, for today and yesterday only.
  const recent = date >= dayBefore(todayIST());
  const days = recent ? [date, 'latest'] : [date];
  let lastError;
  for (const day of days) {
    for (const url of CURRENCY_API_URLS) {
      try {
        const body = await getJson(url(day, from.toLowerCase()));
        if (body === null) break; // this day isn't there: next day
        return validRate(Number(body?.[from.toLowerCase()]?.[to.toLowerCase()]));
      } catch (e) {
        lastError = e; // mirror down: next mirror
      }
    }
  }
  if (lastError) throw lastError;
  return null;
}

/**
 * 1 `from` = rate `to`, for `date` ('YYYY-MM-DD', not in the future).
 * @returns {Promise<{rate: number, date: string}>} date = the date the
 *   rate is for (the requested one)
 * @throws FxUnavailableError (currency not supported, every source down)
 */
export async function getRate(from, to, date) {
  if (from === to) return { rate: 1, date };
  if (!isSupportedCurrency(from) || !isSupportedCurrency(to)) {
    throw new FxUnavailableError(`No exchange rate for ${from} → ${to}`);
  }
  const cached = await query(
    'SELECT rate FROM fx_rates WHERE rate_date = $1 AND base = $2 AND quote = $3',
    [date, from, to],
  );
  if (cached.rows[0]) return { rate: Number(cached.rows[0].rate), date };

  const sources = [];
  if (isEcbCurrency(from) && isEcbCurrency(to)) sources.push(['ecb', fromEcb]);
  sources.push(['currency-api', fromCurrencyApi]);

  for (const [source, fetchRate] of sources) {
    let rate;
    try {
      rate = await fetchRate(from, to, date);
    } catch (e) {
      logger.warn({ err: e.message, source, from, to, date }, '[fx] fetch failed');
      continue;
    }
    if (!rate) continue;
    await query(
      `INSERT INTO fx_rates (rate_date, base, quote, rate, source) VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT DO NOTHING`,
      [date, from, to, rate, source],
    );
    return { rate, date };
  }
  throw new FxUnavailableError('Exchange rates are unavailable right now');
}

/**
 * An expense create/edit body entered in another currency
 * (`originalCurrency` ≠ the group's), converted to the group's currency:
 * amount, payers and split amounts become group-currency amounts that add
 * up exactly; `fx` is what to store (original amount + currency, the rate
 * and its date). `fxRate` in the body overrides the looked-up rate (the
 * app offers it when rates are unavailable). Bodies without
 * originalCurrency come back unchanged.
 * @returns {Promise<{body, fx: object|undefined}>}
 */
export async function prepareFx(body, groupCurrency) {
  const orig = body?.originalCurrency;
  if (!orig || !groupCurrency || orig === groupCurrency) return { body, fx: undefined };
  const bad = (msg) => Object.assign(new Error(msg), { status: 400, code: 'INVALID_CURRENCY' });
  if (!/^[A-Z]{3}$/.test(orig)) throw bad('originalCurrency must be a 3-letter currency code');
  const amount = Number(body.amount);
  if (!Number.isFinite(amount) || amount <= 0) throw bad('amount must be more than 0');

  // Rates exist only up to today; a future-dated expense uses today's.
  const day = toDateOnly(body.expenseDate);
  const today = todayIST();
  const date = day > today ? today : day;
  const rate = body.fxRate != null
    ? Number(body.fxRate)
    : (await getRate(orig, groupCurrency, date)).rate;
  if (!Number.isFinite(rate) || rate <= 0) throw bad('fxRate must be more than 0');

  // Check the entered amounts add up in the currency they were entered in
  // (converting forces the parts to the converted total and would hide a
  // wrong split).
  checkTotals(amount, body.payers !== undefined ? parsePayers(body.payers)
    : [{ userId: body.paidById, amount }], body.participants);

  const total = convertTotal(amount, rate);
  const convert = (parts) => {
    if (!Array.isArray(parts)) return parts;
    const out = convertParts(parts.map((p) => ({ amount: p?.amount ?? 0 })), rate, total);
    return parts.map((p, i) => ({ ...p, amount: Number(out[i]) }));
  };
  return {
    body: {
      ...body,
      amount: Number(total),
      currency: groupCurrency,
      participants: convert(body.participants),
      payers: body.payers !== undefined
        ? convert(body.payers)
        : (body.paidById ? [{ userId: body.paidById, amount: Number(total) }] : undefined),
    },
    fx: {
      originalAmount: amount.toFixed(2),
      originalCurrency: orig,
      fxRate: rate,
      fxDate: date,
    },
  };
}

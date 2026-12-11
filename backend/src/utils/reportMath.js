/**
 * Reports: the date windows and every figure on the Reports screen, from
 * plain rows (no database), so all of it is unit-tested.
 *
 * "Spent" is the caller's own share of expenses (their split rows), "paid"
 * is what they put down (payer rows). Amounts arrive in each group's
 * currency and are converted to the caller's home currency with the given
 * rates; work is in integer paise so totals add up exactly.
 */

const DAY = 86400000;
const toPaise = (v) => Math.round(Number(v || 0) * 100);
const fromPaise = (p) => Math.round(p) / 100;

const ymd = (ms) => new Date(ms).toISOString().slice(0, 10);
const parse = (day) => Date.parse(`${day}T00:00:00Z`);

/** First day of the month `delta` months from the month of `day`. */
function monthStart(day, delta = 0) {
  const d = new Date(parse(day));
  return ymd(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + delta, 1));
}

const MONTHS = { month: 1, quarter: 3, year: 12 };

/**
 * The period on screen and the one before it, as [start, end) days.
 * Month: this calendar month so far; quarter / year: the last 3 / 12
 * calendar months including this one. `elapsedDays` counts today.
 */
export function reportWindows(period, today) {
  const months = MONTHS[period] ?? 1;
  const start = monthStart(today, -(months - 1));
  const end = monthStart(today, 1);
  const prevStart = monthStart(today, -(2 * months - 1));
  return {
    period: MONTHS[period] ? period : 'month',
    start,
    end,
    prevStart,
    prevEnd: start,
    elapsedDays: Math.round((parse(today) - parse(start)) / DAY) + 1,
    // Month view: one bar a day; longer: one a month.
    bucket: months === 1 ? 'day' : 'month',
  };
}

/** Every bucket key of the window, so empty days / months still show. */
export function bucketKeys(win, today) {
  const keys = [];
  if (win.bucket === 'day') {
    for (let t = parse(win.start); t <= parse(today); t += DAY) keys.push(ymd(t));
  } else {
    for (let m = win.start; m < win.end; m = monthStart(m, 1)) keys.push(m.slice(0, 7));
  }
  return keys;
}

const pct = (cur, prev) => (prev > 0 ? Math.round(((cur - prev) / prev) * 1000) / 10 : null);

/**
 * @param {object} p
 * @param {Array} p.expenses  {id, description, category, day, group_id,
 *   group_name, group_kind, currency, amount, share, paid}
 * @param {Array} p.people    {expense_id, user_id, name, share} — the
 *   other people on the caller's expenses this period
 * @param {Array} p.settlements {currency, amount, direction: 'out'|'in'}
 * @param {object} p.win      reportWindows()
 * @param {string} p.today
 * @param {(code) => number|null} p.rate  group currency → home; null = no rate
 */
export function buildReport({ expenses, people, settlements, win, today, rate }) {
  let approx = false;
  const missing = new Set();
  const conv = (amount, code) => {
    const r = rate(code);
    if (r == null) { missing.add(code); return null; }
    if (r !== 1) approx = true;
    return Math.round(toPaise(amount) * r);
  };

  const cur = [];
  let prevSpent = 0;
  const prevByCat = new Map();
  for (const e of expenses) {
    const share = conv(e.share, e.currency);
    const paid = conv(e.paid, e.currency);
    const total = conv(e.amount, e.currency);
    if (share == null) continue;
    if (e.day < win.start) {
      prevSpent += share;
      prevByCat.set(e.category, (prevByCat.get(e.category) ?? 0) + share);
    } else {
      cur.push({ ...e, share, paid, total });
    }
  }

  const spent = cur.reduce((s, e) => s + e.share, 0);
  const paid = cur.reduce((s, e) => s + e.paid, 0);

  // Categories.
  const cats = new Map();
  for (const e of cur) {
    if (e.share <= 0) continue;
    const c = cats.get(e.category) ?? { amount: 0, count: 0 };
    c.amount += e.share;
    c.count += 1;
    cats.set(e.category, c);
  }
  const categories = [...cats]
    .map(([category, c]) => ({
      category,
      amount: fromPaise(c.amount),
      count: c.count,
      percent: spent > 0 ? Math.round((c.amount / spent) * 1000) / 10 : 0,
      prevAmount: fromPaise(prevByCat.get(category) ?? 0),
      changePercent: pct(c.amount, prevByCat.get(category) ?? 0),
    }))
    .sort((a, b) => b.amount - a.amount);

  // Trend.
  const keyOf = (day) => (win.bucket === 'day' ? day : day.slice(0, 7));
  const trendMap = new Map(bucketKeys(win, today).map((k) => [k, { spent: 0, paid: 0 }]));
  for (const e of cur) {
    const t = trendMap.get(keyOf(e.day));
    if (!t) continue;
    t.spent += e.share;
    t.paid += e.paid;
  }
  const trend = [...trendMap].map(([key, t]) => ({
    key,
    spent: fromPaise(t.spent),
    paid: fromPaise(t.paid),
  }));

  // Weekdays, Monday first.
  const weekdays = Array(7).fill(0);
  for (const e of cur) weekdays[(new Date(parse(e.day)).getUTCDay() + 6) % 7] += e.share;

  // Groups.
  const groupMap = new Map();
  for (const e of cur) {
    const g = groupMap.get(e.group_id) ?? {
      groupId: e.group_id,
      name: e.group_name,
      isDirect: e.group_kind === 'direct',
      spent: 0,
      paid: 0,
      count: 0,
    };
    g.spent += e.share;
    g.paid += e.paid;
    g.count += 1;
    groupMap.set(e.group_id, g);
  }
  const groups = [...groupMap.values()]
    .sort((a, b) => b.spent - a.spent)
    .slice(0, 8)
    .map((g) => ({ ...g, spent: fromPaise(g.spent), paid: fromPaise(g.paid) }));

  // People you shared the most with: their shares of your expenses.
  const curById = new Map(cur.map((e) => [e.id, e]));
  const peopleMap = new Map();
  for (const p of people) {
    const e = curById.get(p.expense_id);
    if (!e) continue;
    const share = conv(p.share, e.currency);
    if (share == null) continue;
    const row = peopleMap.get(p.user_id) ?? { userId: p.user_id, name: p.name, count: 0, amount: 0 };
    row.count += 1;
    row.amount += share;
    peopleMap.set(p.user_id, row);
  }
  const topPeople = [...peopleMap.values()]
    .sort((a, b) => b.count - a.count || b.amount - a.amount)
    .slice(0, 6)
    .map((p) => ({ ...p, amount: fromPaise(p.amount) }));

  const topExpenses = [...cur]
    .filter((e) => e.share > 0)
    .sort((a, b) => b.share - a.share)
    .slice(0, 5)
    .map((e) => ({
      id: e.id,
      description: e.description,
      category: e.category,
      date: e.day,
      groupId: e.group_id,
      groupName: e.group_name,
      amount: fromPaise(e.share),
      total: fromPaise(e.total ?? e.share),
    }));

  let sentOut = 0;
  let received = 0;
  for (const s of settlements) {
    const v = conv(s.amount, s.currency);
    if (v == null) continue;
    if (s.direction === 'out') sentOut += v;
    else received += v;
  }

  const busiest = trend.reduce((best, t) => (t.spent > (best?.spent ?? 0) ? t : best), null);
  const days = Math.max(1, win.elapsedDays);

  return {
    approx,
    missingCurrencies: [...missing],
    summary: {
      spent: fromPaise(spent),
      prevSpent: fromPaise(prevSpent),
      changePercent: pct(spent, prevSpent),
      paid: fromPaise(paid),
      // Paid more than your share: you covered others (they owe you).
      coveredForOthers: fromPaise(Math.max(0, paid - spent)),
      expenseCount: cur.filter((e) => e.share > 0).length,
      avgPerDay: fromPaise(spent / days),
      avgPerExpense: fromPaise(
        cur.some((e) => e.share > 0) ? spent / cur.filter((e) => e.share > 0).length : 0,
      ),
      busiest: busiest && busiest.spent > 0 ? { key: busiest.key, spent: busiest.spent } : null,
    },
    categories,
    trend,
    weekdays: weekdays.map(fromPaise),
    groups,
    topPeople,
    topExpenses,
    settlements: { paid: fromPaise(sentOut), received: fromPaise(received) },
  };
}

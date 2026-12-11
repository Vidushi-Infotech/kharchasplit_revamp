import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildReport, bucketKeys, reportWindows } from '../src/utils/reportMath.js';

test('windows: month, quarter, year and the period before', () => {
  assert.deepEqual(
    (({ start, end, prevStart, prevEnd, elapsedDays, bucket }) => ({ start, end, prevStart, prevEnd, elapsedDays, bucket }))(
      reportWindows('month', '2026-12-04'),
    ),
    { start: '2026-12-01', end: '2027-01-01', prevStart: '2026-11-01', prevEnd: '2026-12-01', elapsedDays: 4, bucket: 'day' },
  );
  const q = reportWindows('quarter', '2026-01-15');
  assert.equal(q.start, '2025-11-01');
  assert.equal(q.prevStart, '2025-08-01');
  assert.equal(q.bucket, 'month');
  const y = reportWindows('year', '2026-12-04');
  assert.equal(y.start, '2026-01-01');
  assert.equal(y.prevStart, '2025-01-01');
  assert.equal(reportWindows('bogus', '2026-12-04').period, 'month');
});

test('buckets: every day so far, or every month', () => {
  assert.deepEqual(bucketKeys(reportWindows('month', '2026-12-03'), '2026-12-03'), ['2026-12-01', '2026-12-02', '2026-12-03']);
  assert.deepEqual(bucketKeys(reportWindows('quarter', '2026-12-03'), '2026-12-03'), ['2026-10', '2026-11', '2026-12']);
});

const e = (over) => ({
  id: 'e1', description: 'Dinner', category: 'food', day: '2026-12-02', group_id: 'g1',
  group_name: 'Goa', group_kind: 'group', currency: 'INR', amount: 1000, share: 250, paid: 0, ...over,
});

test('report: totals in the home currency, change vs last period, breakdowns', () => {
  const win = reportWindows('month', '2026-12-04');
  const r = buildReport({
    win,
    today: '2026-12-04',
    rate: (c) => ({ INR: 1, EUR: 90 })[c] ?? null,
    expenses: [
      e({ id: 'a', share: 250, paid: 1000 }),
      e({ id: 'b', category: 'travel', day: '2026-12-03', share: 100, paid: 0 }),
      // €10 in a euro group → ₹900.
      e({ id: 'c', category: 'food', day: '2026-12-01', group_id: 'g2', group_name: 'Paris', currency: 'EUR', amount: 40, share: 10 }),
      // Last month.
      e({ id: 'd', day: '2026-11-20', share: 500 }),
      // No rate for this one: left out, reported as missing.
      e({ id: 'x', currency: 'XYZ', share: 5 }),
    ],
    people: [
      { expense_id: 'a', user_id: 'u2', name: 'Asha', share: 250 },
      { expense_id: 'b', user_id: 'u2', name: 'Asha', share: 100 },
      { expense_id: 'a', user_id: 'u3', name: 'Ravi', share: 500 },
      { expense_id: 'd', user_id: 'u4', name: 'Old', share: 1 },
    ],
    settlements: [{ currency: 'INR', amount: 300, direction: 'out' }, { currency: 'EUR', amount: 1, direction: 'in' }],
  });

  assert.equal(r.summary.spent, 1250);
  assert.equal(r.summary.prevSpent, 500);
  assert.equal(r.summary.changePercent, 150);
  assert.equal(r.summary.paid, 1000);
  assert.equal(r.summary.coveredForOthers, 0);
  assert.equal(r.summary.expenseCount, 3);
  assert.equal(r.summary.avgPerDay, 312.5);
  assert.deepEqual(r.summary.busiest, { key: '2026-12-01', spent: 900 });
  assert.equal(r.approx, true);
  assert.deepEqual(r.missingCurrencies, ['XYZ']);

  assert.deepEqual(r.categories.map((c) => [c.category, c.amount, c.count, c.percent]), [
    ['food', 1150, 2, 92],
    ['travel', 100, 1, 8],
  ]);
  assert.equal(r.categories[0].prevAmount, 500);
  assert.equal(r.categories[0].changePercent, 130);
  assert.equal(r.categories[1].changePercent, null);

  assert.deepEqual(r.trend.map((t) => t.spent), [900, 250, 100, 0]);
  // 1 Dec 2026 is a Tuesday (index 1), 2 Dec a Wednesday, 3 Dec a Thursday.
  assert.deepEqual(r.weekdays, [0, 900, 250, 100, 0, 0, 0]);

  assert.deepEqual(r.groups.map((g) => [g.name, g.spent, g.count]), [['Paris', 900, 1], ['Goa', 350, 2]]);
  assert.deepEqual(r.topPeople.map((p) => [p.name, p.count, p.amount]), [['Asha', 2, 350], ['Ravi', 1, 500]]);
  assert.deepEqual(r.topExpenses.map((x) => x.id), ['c', 'a', 'b']);
  assert.equal(r.topExpenses[0].total, 3600);
  assert.deepEqual(r.settlements, { paid: 300, received: 90 });
});

test('report: nothing yet', () => {
  const r = buildReport({ win: reportWindows('year', '2026-12-04'), today: '2026-12-04', rate: () => 1, expenses: [], people: [], settlements: [] });
  assert.equal(r.summary.spent, 0);
  assert.equal(r.summary.changePercent, null);
  assert.equal(r.summary.busiest, null);
  assert.equal(r.trend.length, 12);
  assert.deepEqual(r.categories, []);
});

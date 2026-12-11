import { test } from 'node:test';
import assert from 'node:assert/strict';
import ExcelJS from 'exceljs';
import { buildMonthlyWorkbook } from '../src/services/monthlyReportWorkbook.js';
import { monthlySummary, settlementSent, paymentNotReceived } from '../src/services/emailTemplates.js';
import { previousMonth } from '../src/jobs/monthlySummaryJob.js';

const report = {
  currency: 'INR',
  approx: true,
  summary: {
    spent: 1250, prevSpent: 500, changePercent: 150, paid: 2000, coveredForOthers: 750,
    expenseCount: 2, avgPerDay: 41.67, avgPerExpense: 625,
  },
  categories: [{ category: 'food', amount: 1150, count: 1, percent: 92, prevAmount: 500, changePercent: 130 }],
  groups: [{ name: 'Goa trip', isDirect: false, spent: 1250, paid: 2000, count: 2 }],
  topExpenses: [],
  settlements: { paid: 300, received: 0 },
  trend: [{ key: '2026-11-01', spent: 900, paid: 0 }, { key: '2026-11-02', spent: 350, paid: 2000 }],
  rows: [
    { day: '2026-11-01', description: 'Beach shack', category: 'food', group_name: 'Goa trip', amount: '3600', currency: 'INR', share: '900', paid: '0', rate: 1 },
    { day: '2026-11-02', description: 'Taxi', category: 'travel', group_name: 'Paris', amount: '20', currency: 'EUR', share: '5', paid: '20', rate: 70 },
  ],
};

test('previous month: last day, key and label, across a year end', () => {
  assert.deepEqual(previousMonth('2026-12-01'), { lastDay: '2026-11-30', key: '2026-11', label: 'November 2026' });
  assert.deepEqual(previousMonth('2027-01-01'), { lastDay: '2026-12-31', key: '2026-12', label: 'December 2026' });
  assert.equal(previousMonth('2028-03-01').lastDay, '2028-02-29');
});

test('workbook: every sheet, expenses converted to home currency', async () => {
  const buf = await buildMonthlyWorkbook({
    monthLabel: 'November 2026',
    userName: 'Asha',
    report,
    payments: [{ date: '2026-11-03', groupName: 'Goa trip', fromName: 'You', toName: 'Ravi', amount: '300', currency: 'INR', method: 'upi', direction: 'out' }],
    balances: [{ label: 'Ravi owes you', groupName: 'Goa trip', amount: 120, currency: 'INR', youOwe: false }],
  });
  const wb = new ExcelJS.Workbook();
  await wb.xlsx.load(buf);
  assert.deepEqual(wb.worksheets.map((w) => w.name),
    ['Summary', 'Categories', 'Groups', 'Expenses', 'Payments', 'Open balances', 'Daily']);
  const exp = wb.getWorksheet('Expenses');
  assert.equal(exp.getRow(3).getCell('I').value, 350); // €5 × 70
  assert.equal(exp.getRow(4).getCell('I').value, 1250); // total
  assert.equal(wb.getWorksheet('Payments').getRow(2).getCell('H').value, 'UPI');
  assert.equal(wb.getWorksheet('Categories').getRow(2).getCell('A').value, 'Food');
});

test('monthly email carries the attachment and the breakdown', () => {
  const mail = monthlySummary({
    monthLabel: 'November 2026', currency: 'INR', approx: false, spentText: '₹1,250.00',
    changeText: '150% more than the month before (₹500.00)', stats: [['Expenses you were on', '2']],
    categories: [['Food (92%)', '₹1,150.00']], groups: [], topExpenses: [], balances: [],
    hasFile: true, attachments: [{ filename: 'KharchaSplit-2026-11.xlsx', content: Buffer.from('x') }],
  }, { name: 'Asha' });
  assert.match(mail.subject, /November 2026/);
  assert.match(mail.text, /Food \(92%\): ₹1,150.00/);
  assert.match(mail.text, /attached Excel/);
  assert.equal(mail.attachments.length, 1);
});

test('payer receipt and not-received emails', () => {
  const sent = settlementSent({ toUserName: 'Ravi', amount: '300', currencyCode: 'INR', groupName: 'Goa trip', method: 'upi' }, { name: 'Asha' });
  assert.equal(sent.subject, 'You paid Ravi ₹300.00 on KharchaSplit');
  assert.match(sent.text, /Method: UPI/);
  const all = settlementSent({ toUserName: 'Ravi', amount: '300', currencyCode: 'INR', groupName: 'A, B', groupCount: '2' }, { name: 'Asha' });
  assert.match(all.text, /across 2 groups \(A, B\)/);
  const nr = paymentNotReceived({ toUserName: 'Ravi', amount: '300', currencyCode: 'INR', groupName: 'Goa trip' }, { name: 'Asha' });
  assert.match(nr.subject, /didn't receive your ₹300.00/);
});

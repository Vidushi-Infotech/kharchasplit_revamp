import ExcelJS from 'exceljs';

/**
 * The monthly summary's .xlsx: one sheet each for the summary, categories,
 * groups, every expense, payments, open balances and the daily trend.
 *
 * Amounts in the user's home currency are plain numbers formatted with the
 * currency code, so the sheet can be summed and filtered; each expense also
 * keeps its original amount and currency.
 *
 * @param {object} p
 * @param {string} p.monthLabel  "November 2026"
 * @param {string} p.userName
 * @param {object} p.report      reportsService.getUserReport(..., { withRows: true })
 * @param {Array}  p.payments    { date, groupName, fromName, toName, amount, currency, method, notes, direction }
 * @param {Array}  p.balances    { label, groupName, amount, currency, youOwe }
 * @returns {Promise<Buffer>}
 */
export async function buildMonthlyWorkbook({ monthLabel, userName, report, payments, balances }) {
  const home = report.currency;
  const moneyFmt = `#,##0.00 "${home}"`;
  const wb = new ExcelJS.Workbook();
  wb.creator = 'KharchaSplit';
  wb.created = new Date();

  const sheet = (name, columns) => {
    const ws = wb.addWorksheet(name, { views: [{ state: 'frozen', ySplit: 1 }] });
    ws.columns = columns.map(([header, key, width, fmt]) => ({
      header, key, width, style: fmt ? { numFmt: fmt } : {},
    }));
    const head = ws.getRow(1);
    head.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    head.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0D9D6F' } };
    head.alignment = { vertical: 'middle' };
    head.height = 22;
    return ws;
  };
  const totalRow = (ws, values) => {
    const row = ws.addRow(values);
    row.font = { bold: true };
    row.border = { top: { style: 'thin', color: { argb: 'FFBFBFBF' } } };
  };

  // Summary ------------------------------------------------------------------
  const s = report.summary;
  const summary = wb.addWorksheet('Summary');
  summary.columns = [{ width: 34 }, { width: 26 }];
  summary.addRow([`KharchaSplit · ${monthLabel}`]).font = { bold: true, size: 16 };
  summary.addRow([userName || '']).font = { color: { argb: 'FF5A6478' } };
  summary.addRow([]);
  const lines = [
    ['Your share of expenses', s.spent, moneyFmt],
    ['Previous month', s.prevSpent, moneyFmt],
    ['Change', s.changePercent == null ? '—' : s.changePercent / 100, '+0.0%;-0.0%;0%'],
    ['You paid for expenses', s.paid, moneyFmt],
    ['Covered for others', s.coveredForOthers, moneyFmt],
    ['Expenses', s.expenseCount],
    ['Average per day', s.avgPerDay, moneyFmt],
    ['Average per expense', s.avgPerExpense, moneyFmt],
    ['Payments you made', report.settlements.paid, moneyFmt],
    ['Payments you received', report.settlements.received, moneyFmt],
    ['Currency', home],
  ];
  for (const [label, value, fmt] of lines) {
    const row = summary.addRow([label, value]);
    row.getCell(1).font = { color: { argb: 'FF5A6478' } };
    if (fmt && typeof value === 'number') row.getCell(2).numFmt = fmt;
    row.getCell(2).alignment = { horizontal: 'right' };
  }
  if (report.approx) {
    summary.addRow([]);
    summary.addRow([`Amounts in other currencies are converted to ${home} at the rate on the last day of the month.`])
      .font = { italic: true, color: { argb: 'FF5A6478' } };
  }

  // Categories ---------------------------------------------------------------
  const cats = sheet('Categories', [
    ['Category', 'category', 22], ['Your share', 'amount', 16, moneyFmt], ['Expenses', 'count', 10],
    ['% of month', 'percent', 12, '0.0%'], ['Previous month', 'prevAmount', 16, moneyFmt],
    ['Change', 'change', 10, '+0.0%;-0.0%;0%'],
  ]);
  for (const c of report.categories) {
    cats.addRow({
      category: titleCase(c.category), amount: c.amount, count: c.count, percent: c.percent / 100,
      prevAmount: c.prevAmount, change: c.changePercent == null ? '—' : c.changePercent / 100,
    });
  }
  totalRow(cats, { category: 'Total', amount: s.spent, count: s.expenseCount });

  // Groups -------------------------------------------------------------------
  const groups = sheet('Groups', [
    ['Group', 'name', 28], ['Your share', 'spent', 16, moneyFmt], ['You paid', 'paid', 16, moneyFmt],
    ['Expenses', 'count', 10],
  ]);
  for (const g of report.groups) {
    groups.addRow({ name: g.isDirect ? `${g.name} (1:1)` : g.name, spent: g.spent, paid: g.paid, count: g.count });
  }

  // Expenses -----------------------------------------------------------------
  const exp = sheet('Expenses', [
    ['Date', 'date', 12, 'dd mmm yyyy'], ['Description', 'description', 32], ['Category', 'category', 16],
    ['Group', 'group', 24], ['Total', 'amount', 14, '#,##0.00'], ['Currency', 'currency', 10],
    ['Your share', 'share', 14, '#,##0.00'], ['You paid', 'paid', 14, '#,##0.00'],
    [`Your share (${home})`, 'shareHome', 18, moneyFmt],
  ]);
  let shareTotal = 0;
  for (const e of report.rows || []) {
    const shareHome = e.rate == null ? null : round2(Number(e.share) * e.rate);
    if (shareHome != null) shareTotal += shareHome;
    exp.addRow({
      date: dateOf(e.day), description: e.description, category: titleCase(e.category),
      group: e.group_name, amount: Number(e.amount), currency: e.currency,
      share: Number(e.share), paid: Number(e.paid), shareHome,
    });
  }
  totalRow(exp, { description: 'Total', shareHome: round2(shareTotal) });
  exp.autoFilter = { from: 'A1', to: 'I1' };

  // Payments -----------------------------------------------------------------
  const pay = sheet('Payments', [
    ['Date', 'date', 12, 'dd mmm yyyy'], ['Direction', 'direction', 12], ['From', 'from', 20],
    ['To', 'to', 20], ['Group', 'group', 24], ['Amount', 'amount', 14, '#,##0.00'],
    ['Currency', 'currency', 10], ['Method', 'method', 14], ['Note', 'notes', 30],
  ]);
  for (const p of payments) {
    pay.addRow({
      date: dateOf(p.date), direction: p.direction === 'out' ? 'You paid' : 'You received',
      from: p.fromName, to: p.toName, group: p.groupName, amount: Number(p.amount),
      currency: p.currency, method: METHODS[p.method] || p.method || '', notes: p.notes || '',
    });
  }

  // Open balances ------------------------------------------------------------
  const bal = sheet('Open balances', [
    ['', 'label', 34], ['Group', 'group', 24], ['Amount', 'amount', 14, '#,##0.00'], ['Currency', 'currency', 10],
  ]);
  for (const b of balances) {
    const row = bal.addRow({ label: b.label, group: b.groupName, amount: Number(b.amount), currency: b.currency });
    row.getCell('amount').font = { color: { argb: b.youOwe ? 'FFD64545' : 'FF0D9D6F' } };
  }

  // Daily trend --------------------------------------------------------------
  const trend = sheet('Daily', [
    ['Date', 'date', 12, 'dd mmm yyyy'], ['Your share', 'spent', 16, moneyFmt], ['You paid', 'paid', 16, moneyFmt],
  ]);
  for (const t of report.trend) trend.addRow({ date: dateOf(t.key), spent: t.spent, paid: t.paid });

  return Buffer.from(await wb.xlsx.writeBuffer());
}

const METHODS = { cash: 'Cash', upi: 'UPI', bank_transfer: 'Bank transfer', other: 'Other' };
const round2 = (n) => Math.round(n * 100) / 100;
const titleCase = (s) => String(s || 'other').replace(/(^|[_\s-])(\w)/g, (_, sep, c) => `${sep ? ' ' : ''}${c.toUpperCase()}`);

/** 'YYYY-MM-DD' (or a Date) → a Date at UTC midnight, so Excel shows that day. */
function dateOf(v) {
  if (!v) return null;
  const s = v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10);
  return new Date(`${s}T00:00:00Z`);
}

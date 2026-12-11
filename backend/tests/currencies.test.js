import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CURRENCIES, toCurrencyCode, isEcbCurrency } from '../src/utils/currencies.js';
import { formatMoney } from '../src/utils/currency.js';
import { parseCurrencyFields } from '../src/controllers/userController.js';

test('every store country currency is there; the 8 ECB skips are marked', () => {
  for (const c of ['EUR', 'INR', 'USD', 'GBP', 'CHF', 'NOK', 'SEK', 'DKK', 'ISK',
    'PLN', 'CZK', 'HUF', 'RON', 'TRY']) assert.ok(isEcbCurrency(c), c);
  for (const c of ['ALL', 'BAM', 'BYN', 'MDL', 'MKD', 'RSD', 'RUB', 'UAH']) {
    assert.ok(toCurrencyCode(c), c);
    assert.equal(isEcbCurrency(c), false, c);
  }
  assert.equal(new Set(CURRENCIES.map((c) => c.symbol)).size, CURRENCIES.length);
});

test('codes and older apps\' symbols both become codes', () => {
  assert.equal(toCurrencyCode('eur'), 'EUR');
  assert.equal(toCurrencyCode('₹'), 'INR');
  assert.equal(toCurrencyCode('S$'), 'SGD');
  assert.equal(toCurrencyCode('AED'), undefined);
  assert.equal(toCurrencyCode(''), undefined);
});

test('money text', () => {
  assert.equal(formatMoney('123456', 'INR'), '₹1,23,456.00');
  assert.equal(formatMoney(1234.5, 'EUR'), '€1,234.50');
  assert.equal(formatMoney(1234, 'JPY'), '¥1,234');
  assert.equal(formatMoney(500, 'AED'), 'AED 500.00');
  assert.equal(formatMoney(9), '₹9.00');
});

test('profile currency fields', () => {
  assert.deepEqual(parseCurrencyFields({ preferredCurrency: 'eur' }),
    { preferredCurrency: 'EUR', currencySource: 'manual' });
  assert.deepEqual(
    parseCurrencyFields({ preferredCurrency: 'EUR', currencySource: 'auto', countryCode: 'de', timezone: 'Europe/Berlin' }),
    { preferredCurrency: 'EUR', currencySource: 'auto', countryCode: 'DE', timezone: 'Europe/Berlin' });
  assert.deepEqual(parseCurrencyFields({ name: 'x' }), {});
  assert.throws(() => parseCurrencyFields({ preferredCurrency: 'XYZ' }));
  assert.throws(() => parseCurrencyFields({ countryCode: 'Germany' }));
  assert.throws(() => parseCurrencyFields({ timezone: 'Mars/Base' }));
});

test('a recurring template converts and still adds up', async () => {
  const { convertTemplate } = await import('../src/services/groupCurrencyService.js');
  const t = convertTemplate({
    amount: '100.00', currency: 'INR',
    payers: [{ userId: 'a', amount: '100.00' }],
    participants: [{ userId: 'a', amount: 33.33 }, { userId: 'b', amount: 33.33 }, { userId: 'c', amount: 33.34 }],
    splitMeta: { mode: 'adjustment', adjustments: { a: 10 } },
  }, 0.0098561, 'EUR');
  assert.equal(t.currency, 'EUR');
  assert.equal(t.amount, '0.99');
  const cents = (xs) => xs.reduce((s, p) => s + Math.round(p.amount * 100), 0);
  assert.equal(cents(t.participants), 99);
  assert.equal(cents(t.payers), 99);
  assert.equal(t.splitMeta.adjustments.a, 0.1);
});

test('totals across currencies are converted to the home currency', async () => {
  const { totalsByCurrency } = await import('../src/services/homeTotals.js');
  const cur = { g1: 'INR', g2: 'EUR', g3: 'AED' };
  const rates = { EUR: 100 };
  const t = await totalsByCurrency(
    [
      { group_id: 'g1', net: 500 }, // owed ₹500
      { group_id: 'g1', net: -200 }, // owe ₹200
      { group_id: 'g2', net: 10 }, // owed €10 = ₹1000
      { group_id: 'g3', net: 50 }, // no rate
    ],
    (g) => cur[g], 'INR',
    async (from) => { if (!rates[from]) throw new Error('no rate'); return rates[from]; },
  );
  assert.equal(t.you_are_owed, '1500.00');
  assert.equal(t.you_owe, '200.00');
  assert.equal(t.total, '1300.00');
  assert.equal(t.approx, true);
  assert.equal(t.incomplete, true);
  assert.equal(t.byCurrency[0].currency, 'INR');
  assert.equal(t.byCurrency.length, 3);
});

test('one currency, nothing approximate', async () => {
  const { totalsByCurrency } = await import('../src/services/homeTotals.js');
  const t = await totalsByCurrency([{ group_id: 'g', net: -12.5 }], () => 'EUR', 'EUR',
    async () => { throw new Error('not called'); });
  assert.deepEqual([t.you_owe, t.approx, t.incomplete], ['12.50', false, false]);
});

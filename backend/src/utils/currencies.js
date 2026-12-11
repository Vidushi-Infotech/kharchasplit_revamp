/**
 * Every currency the app can use: for an expense, a group, a payment or a
 * user's home currency. The app has the same list
 * (frontend/lib/core/utils/currency_catalog.dart).
 *
 * `ecb`: the European Central Bank publishes a rate (Frankfurter). The
 * others (countries the app is sold in that ECB skips) get theirs from
 * currency-api; see services/fxService.js.
 * `decimals`: ISO 4217 minor units.
 */
export const CURRENCIES = [
  ['INR', 'Indian Rupee', '₹', 2, true],
  ['USD', 'US Dollar', '$', 2, true],
  ['EUR', 'Euro', '€', 2, true],
  ['GBP', 'British Pound', '£', 2, true],
  ['SGD', 'Singapore Dollar', 'S$', 2, true],
  ['THB', 'Thai Baht', '฿', 2, true],
  ['MYR', 'Malaysian Ringgit', 'RM', 2, true],
  ['IDR', 'Indonesian Rupiah', 'Rp', 2, true],
  ['JPY', 'Japanese Yen', '¥', 0, true],
  ['AUD', 'Australian Dollar', 'A$', 2, true],
  ['CAD', 'Canadian Dollar', 'C$', 2, true],
  ['CHF', 'Swiss Franc', 'CHF', 2, true],
  ['HKD', 'Hong Kong Dollar', 'HK$', 2, true],
  ['NZD', 'New Zealand Dollar', 'NZ$', 2, true],
  ['BRL', 'Brazilian Real', 'R$', 2, true],
  ['CNY', 'Chinese Yuan', 'CN¥', 2, true],
  ['CZK', 'Czech Koruna', 'Kč', 2, true],
  ['DKK', 'Danish Krone', 'DKK', 2, true],
  ['HUF', 'Hungarian Forint', 'Ft', 2, true],
  ['ILS', 'Israeli Shekel', '₪', 2, true],
  ['ISK', 'Icelandic Króna', 'ISK', 0, true],
  ['KRW', 'South Korean Won', '₩', 0, true],
  ['MXN', 'Mexican Peso', 'MX$', 2, true],
  ['NOK', 'Norwegian Krone', 'NOK', 2, true],
  ['PHP', 'Philippine Peso', '₱', 2, true],
  ['PLN', 'Polish Złoty', 'zł', 2, true],
  ['RON', 'Romanian Leu', 'lei', 2, true],
  ['SEK', 'Swedish Krona', 'SEK', 2, true],
  ['TRY', 'Turkish Lira', '₺', 2, true],
  ['ZAR', 'South African Rand', 'R', 2, true],
  ['ALL', 'Albanian Lek', 'ALL', 2, false],
  ['BAM', 'Bosnia-Herzegovina Mark', 'KM', 2, false],
  ['BYN', 'Belarusian Ruble', 'Br', 2, false],
  ['MDL', 'Moldovan Leu', 'MDL', 2, false],
  ['MKD', 'Macedonian Denar', 'ден', 2, false],
  ['RSD', 'Serbian Dinar', 'RSD', 2, false],
  ['RUB', 'Russian Ruble', '₽', 2, false],
  ['UAH', 'Ukrainian Hryvnia', '₴', 2, false],
].map(([code, name, symbol, decimals, ecb]) => ({ code, name, symbol, decimals, ecb }));

const BY_CODE = new Map(CURRENCIES.map((c) => [c.code, c]));

/** The catalogue entry for an ISO code (any case), or undefined. */
export function currencyInfo(code) {
  return code ? BY_CODE.get(String(code).trim().toUpperCase()) : undefined;
}

export function isSupportedCurrency(code) {
  return currencyInfo(code) !== undefined;
}

/** Whether the European Central Bank publishes this currency's rate. */
export function isEcbCurrency(code) {
  return currencyInfo(code)?.ecb === true;
}

/**
 * An ISO code from what a client sent: a code ("eur") or, from older apps,
 * the symbol they show ("₹", "€"). Undefined when it is neither.
 */
export function toCurrencyCode(value) {
  if (value === null || value === undefined) return undefined;
  const v = String(value).trim();
  const byCode = currencyInfo(v);
  if (byCode) return byCode.code;
  return CURRENCIES.find((c) => c.symbol === v)?.code;
}

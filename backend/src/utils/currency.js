/**
 * Shared currency helpers for push bodies and emails. Previously each
 * notification helper carried its own copy of the symbol map.
 */
import { currencyInfo } from './currencies.js';

/** '₹' for 'INR', 'S$' for 'SGD'; unknown codes fall back to the code. */
export function currencySymbol(code) {
  if (!code) return '₹';
  return currencyInfo(code)?.symbol || code;
}

/**
 * '₹1,23,456.00', '€1,234.50', '¥1,234', 'AED 500.00'. Amount may arrive
 * as a NUMERIC string from Postgres. Rupees use Indian grouping.
 */
export function formatMoney(amount, code) {
  const info = currencyInfo(code || 'INR');
  const sym = currencySymbol(code);
  const decimals = info?.decimals ?? 2;
  const num = new Intl.NumberFormat(sym === '₹' ? 'en-IN' : 'en-US', {
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals,
  }).format(Number(amount) || 0);
  // Letter symbols read better with a space ("AED 500.00", "CHF 12.00").
  return /^[A-Za-z]{2,}$/.test(sym) ? `${sym} ${num}` : `${sym}${num}`;
}

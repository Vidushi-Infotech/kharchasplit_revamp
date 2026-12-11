/**
 * A payment link outside India, where UPI doesn't exist: the user's
 * PayPal.me or Revolut.me page. Stored as https://paypal.me/<name> or
 * https://revolut.me/<name>; only those two hosts, so the app never opens
 * an arbitrary site from someone's profile.
 *
 * Accepts the link as people copy it: "paypal.me/asha", "https://www.
 * paypal.com/paypalme/asha", "revolut.me/asha", "@asha" is not enough.
 */
const PATTERNS = [
  [/^(?:https?:\/\/)?(?:www\.)?paypal\.me\/([A-Za-z0-9._-]{1,40})\/?$/i, 'paypal'],
  [/^(?:https?:\/\/)?(?:www\.)?paypal\.com\/paypalme\/([A-Za-z0-9._-]{1,40})\/?$/i, 'paypal'],
  [/^(?:https?:\/\/)?(?:www\.)?revolut\.me\/([A-Za-z0-9._-]{1,40})\/?$/i, 'revolut'],
];

/**
 * @returns {string|null} the normalised link, or null for empty input
 *   (= clear it).
 * @throws {Error} with `.status = 400` when it isn't a PayPal.me /
 *   Revolut.me link.
 */
export function normalizePaymentLink(value) {
  if (value === null || value === undefined) return null;
  const v = String(value).trim();
  if (v === '') return null;
  for (const [re, kind] of PATTERNS) {
    const m = v.match(re);
    if (m) return kind === 'paypal' ? `https://paypal.me/${m[1]}` : `https://revolut.me/${m[1]}`;
  }
  const err = new Error('Enter your PayPal.me or Revolut.me link, like paypal.me/yourname');
  err.status = 400;
  throw err;
}

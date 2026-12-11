import '../../../core/utils/currency_catalog.dart';

/// PayPal.me / Revolut.me links: how people outside India get paid (no
/// UPI there). Same rules as the server (backend/src/utils/paymentLink.js).

enum PaymentLinkKind { paypal, revolut }

final _patterns = <(RegExp, PaymentLinkKind)>[
  (
    RegExp(
      r'^(?:https?://)?(?:www\.)?paypal\.me/([A-Za-z0-9._-]{1,40})/?$',
      caseSensitive: false,
    ),
    PaymentLinkKind.paypal,
  ),
  (
    RegExp(
      r'^(?:https?://)?(?:www\.)?paypal\.com/paypalme/([A-Za-z0-9._-]{1,40})/?$',
      caseSensitive: false,
    ),
    PaymentLinkKind.paypal,
  ),
  (
    RegExp(
      r'^(?:https?://)?(?:www\.)?revolut\.me/([A-Za-z0-9._-]{1,40})/?$',
      caseSensitive: false,
    ),
    PaymentLinkKind.revolut,
  ),
];

/// "https://paypal.me/asha" from however it was pasted; "" for empty;
/// null when it isn't a PayPal.me / Revolut.me link.
String? normalizePaymentLink(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return '';
  for (final (re, kind) in _patterns) {
    final m = re.firstMatch(v);
    if (m == null) continue;
    return kind == PaymentLinkKind.paypal
        ? 'https://paypal.me/${m[1]}'
        : 'https://revolut.me/${m[1]}';
  }
  return null;
}

PaymentLinkKind? paymentLinkKind(String link) {
  final l = link.toLowerCase();
  if (l.contains('paypal.')) return PaymentLinkKind.paypal;
  if (l.contains('revolut.me')) return PaymentLinkKind.revolut;
  return null;
}

String paymentLinkName(PaymentLinkKind kind) => switch (kind) {
  PaymentLinkKind.paypal => 'PayPal',
  PaymentLinkKind.revolut => 'Revolut',
};

/// The page to open to pay [amount] in [currency]. PayPal.me fills the
/// amount in ("…/45.00EUR"); Revolut.me opens on the person and the payer
/// types it.
Uri paymentLinkUri(String link, double amount, String currency) {
  final base = Uri.parse(link);
  if (paymentLinkKind(link) != PaymentLinkKind.paypal || amount <= 0) {
    return base;
  }
  final code = CurrencyCatalog.codeFor(currency) ?? currency.toUpperCase();
  final digits = CurrencyCatalog.decimalsFor(code);
  final segments = [...base.pathSegments.where((s) => s.isNotEmpty)];
  return base.replace(
    pathSegments: [...segments, '${amount.toStringAsFixed(digits)}$code'],
  );
}

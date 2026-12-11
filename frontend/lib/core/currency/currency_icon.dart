import 'package:flutter/material.dart';

import '../utils/currency_catalog.dart';
import 'app_currency.dart';

/// The Material icon for a currency's sign, for amount fields: ₹ for
/// rupees, € for euros, $ for the dollars, and a plain money icon for a
/// currency without its own.
IconData currencyIcon([String? currency]) {
  final code = CurrencyCatalog.codeFor(currency ?? AppCurrency.home);
  return switch (code) {
    'INR' => Icons.currency_rupee_rounded,
    'EUR' => Icons.euro_rounded,
    'GBP' => Icons.currency_pound_rounded,
    'USD' || 'CAD' || 'AUD' || 'NZD' || 'SGD' || 'HKD' || 'MXN' || 'BRL' =>
      Icons.attach_money_rounded,
    'JPY' || 'CNY' => Icons.currency_yen_rounded,
    'CHF' => Icons.currency_franc_rounded,
    'TRY' => Icons.currency_lira_rounded,
    'RUB' => Icons.currency_ruble_rounded,
    _ => Icons.payments_outlined,
  };
}

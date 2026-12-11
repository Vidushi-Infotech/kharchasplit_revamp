import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../currency/app_currency.dart';
import 'currency_catalog.dart';

/// Money as text, for any currency in [CurrencyCatalog].
///
/// `currency` may be an ISO code ("EUR") or the symbol the app shows
/// ("€"). Rupees always use Indian grouping (₹1,00,000.00); every other
/// currency is written the way the phone's region writes it (Germany:
/// "1.234,56 €", US: "€1,234.56"). Yen, won and króna get no decimals.
/// Without a currency, amounts are in the user's home currency
/// ([AppCurrency.home]).
class CurrencyFormatter {
  /// The symbol for an ISO code ("INR" → "₹", "SGD" → "S$"). A symbol or
  /// an unknown code comes back as it is.
  static String symbolFor(String input) {
    final code = CurrencyCatalog.codeFor(input);
    return code == null ? input : CurrencyCatalog.symbolFor(code);
  }

  /// The phone's region, as a locale intl can format numbers in. Tests
  /// can pin it.
  @visibleForTesting
  static String? localeOverride;

  static String get _locale {
    if (localeOverride != null) return localeOverride!;
    final l = PlatformDispatcher.instance.locale;
    final tag = l.countryCode == null || l.countryCode!.isEmpty
        ? l.languageCode
        : '${l.languageCode}_${l.countryCode}';
    return Intl.verifiedLocale(
          tag,
          NumberFormat.localeExists,
          onFailure: (_) => 'en_US',
        ) ??
        'en_US';
  }

  /// [amount] with its currency sign. Negative amounts are written without
  /// a sign unless [showSign] (callers colour them instead).
  /// [decimalPlaces] defaults to the currency's own (0 for yen).
  static String format(
    double amount, {
    String? currency,
    bool showSign = false,
    int? decimalPlaces,
  }) {
    currency ??= AppCurrency.home;
    final symbol = symbolFor(currency);
    final digits = decimalPlaces ?? CurrencyCatalog.decimalsFor(currency);
    final absAmount = amount.abs();
    final String formatted;
    if (symbol == '₹') {
      formatted = '₹${_formatIndian(absAmount, digits)}';
    } else {
      formatted = NumberFormat.currency(
        locale: _locale,
        symbol: symbol,
        decimalDigits: digits,
      ).format(absAmount);
    }
    if (!showSign) return formatted;
    return amount >= 0 ? '+$formatted' : '-$formatted';
  }

  /// 100000 → "1,00,000.00" (groups of 3, then 2, 2, …).
  static String _formatIndian(double amount, int decimalPlaces) {
    final fixed = amount.toStringAsFixed(decimalPlaces);
    final parts = fixed.split('.');
    final integerPart = parts[0];
    final reversed = integerPart.split('').reversed.toList();
    final chunks = <String>[];
    for (var i = 0; i < reversed.length; i++) {
      if (i == 3 || (i > 3 && (i - 3) % 2 == 0)) chunks.add(',');
      chunks.add(reversed[i]);
    }
    final grouped = chunks.reversed.join();
    return parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  }

  /// "₹1,00,000.50" → 100000.50. Takes any currency sign and the
  /// separators the app writes.
  static double? parse(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[^\d.,\-]'), '')
        .replaceAll(',', '');
    return double.tryParse(cleaned);
  }

  /// Short form for cards: ₹1.2L / ₹3.4Cr for rupees, €1.2K / €3.4M for
  /// the rest.
  static String compact(double amount, {String? currency}) {
    currency ??= AppCurrency.home;
    final symbol = symbolFor(currency);
    final a = amount.abs();
    String short(double v, String unit) =>
        '$symbol${(amount / v).toStringAsFixed(1)}$unit';
    if (symbol == '₹') {
      if (a >= 10000000) return short(10000000, 'Cr');
      if (a >= 100000) return short(100000, 'L');
      if (a >= 1000) return short(1000, 'K');
    } else {
      if (a >= 1000000000) return short(1000000000, 'B');
      if (a >= 1000000) return short(1000000, 'M');
      if (a >= 1000) return short(1000, 'K');
    }
    return format(amount, currency: currency);
  }

  /// "+" for more than 0, "-" for less, "" for 0.
  static String getSignPrefix(double amount) {
    if (amount > 0) return '+';
    if (amount < 0) return '-';
    return '';
  }
}

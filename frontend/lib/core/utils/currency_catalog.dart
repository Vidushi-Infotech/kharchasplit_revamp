/// Currencies the app knows: what an expense, a group or a user's home
/// currency can be in.
///
/// Exactly the ones the server can convert (backend/src/utils/currencies.js
/// has the same list). Rates come from the European Central Bank
/// (Frankfurter) for 30 of them, and from fawazahmed0/currency-api for the
/// 8 that ECB does not publish (Albania, Belarus, Bosnia, Moldova, North
/// Macedonia, Russia, Serbia, Ukraine: countries the app is sold in).
class CurrencyInfo {
  const CurrencyInfo(this.code, this.name, this.symbol, [this.decimals = 2]);

  /// ISO 4217, e.g. "USD".
  final String code;
  final String name;

  /// Shown before amounts. Unambiguous: "A$" not "$" for Australia; the
  /// code itself where several currencies share a sign (kr, Fr).
  final String symbol;

  /// Digits after the decimal point (ISO 4217 minor units): 0 for yen,
  /// won and Icelandic króna, 2 for the rest.
  final int decimals;
}

class CurrencyCatalog {
  CurrencyCatalog._();

  /// Most-used first (Indian travellers), then the rest A–Z. The picker
  /// shows the group's currency and recently used ones above this.
  static const all = <CurrencyInfo>[
    CurrencyInfo('INR', 'Indian Rupee', '₹'),
    CurrencyInfo('USD', 'US Dollar', r'$'),
    CurrencyInfo('EUR', 'Euro', '€'),
    CurrencyInfo('GBP', 'British Pound', '£'),
    CurrencyInfo('SGD', 'Singapore Dollar', r'S$'),
    CurrencyInfo('THB', 'Thai Baht', '฿'),
    CurrencyInfo('MYR', 'Malaysian Ringgit', 'RM'),
    CurrencyInfo('IDR', 'Indonesian Rupiah', 'Rp'),
    CurrencyInfo('JPY', 'Japanese Yen', '¥', 0),
    CurrencyInfo('AUD', 'Australian Dollar', r'A$'),
    CurrencyInfo('CAD', 'Canadian Dollar', r'C$'),
    CurrencyInfo('CHF', 'Swiss Franc', 'CHF'),
    CurrencyInfo('HKD', 'Hong Kong Dollar', r'HK$'),
    CurrencyInfo('NZD', 'New Zealand Dollar', r'NZ$'),
    CurrencyInfo('BRL', 'Brazilian Real', r'R$'),
    CurrencyInfo('CNY', 'Chinese Yuan', 'CN¥'),
    CurrencyInfo('CZK', 'Czech Koruna', 'Kč'),
    CurrencyInfo('DKK', 'Danish Krone', 'DKK'),
    CurrencyInfo('HUF', 'Hungarian Forint', 'Ft'),
    CurrencyInfo('ILS', 'Israeli Shekel', '₪'),
    CurrencyInfo('ISK', 'Icelandic Króna', 'ISK', 0),
    CurrencyInfo('KRW', 'South Korean Won', '₩', 0),
    CurrencyInfo('MXN', 'Mexican Peso', r'MX$'),
    CurrencyInfo('NOK', 'Norwegian Krone', 'NOK'),
    CurrencyInfo('PHP', 'Philippine Peso', '₱'),
    CurrencyInfo('PLN', 'Polish Złoty', 'zł'),
    CurrencyInfo('RON', 'Romanian Leu', 'lei'),
    CurrencyInfo('SEK', 'Swedish Krona', 'SEK'),
    CurrencyInfo('TRY', 'Turkish Lira', '₺'),
    CurrencyInfo('ZAR', 'South African Rand', 'R'),
    // Not published by ECB; rates from currency-api.
    CurrencyInfo('ALL', 'Albanian Lek', 'ALL'),
    CurrencyInfo('BAM', 'Bosnia-Herzegovina Mark', 'KM'),
    CurrencyInfo('BYN', 'Belarusian Ruble', 'Br'),
    CurrencyInfo('MDL', 'Moldovan Leu', 'MDL'),
    CurrencyInfo('MKD', 'Macedonian Denar', 'ден'),
    CurrencyInfo('RSD', 'Serbian Dinar', 'RSD'),
    CurrencyInfo('RUB', 'Russian Ruble', '₽'),
    CurrencyInfo('UAH', 'Ukrainian Hryvnia', '₴'),
  ];

  static CurrencyInfo? byCode(String? code) {
    if (code == null) return null;
    final c = code.toUpperCase();
    for (final info in all) {
      if (info.code == c) return info;
    }
    return null;
  }

  /// Symbol for [code], or the code itself for one not in the list (a
  /// group in, say, AED still shows "AED").
  static String symbolFor(String code) => byCode(code)?.symbol ?? code;

  /// The ISO code for a code or a symbol the app shows ("₹" → "INR",
  /// "S\$" → "SGD", "sgd" → "SGD"), or null when it is neither. Symbols
  /// are unique in [all], so this undoes [symbolFor].
  static String? codeFor(String? codeOrSymbol) {
    if (codeOrSymbol == null) return null;
    final s = codeOrSymbol.trim();
    final byIso = byCode(s);
    if (byIso != null) return byIso.code;
    for (final info in all) {
      if (info.symbol == s) return info.code;
    }
    return null;
  }

  /// Digits after the decimal point for [codeOrSymbol] (2 when unknown).
  static int decimalsFor(String? codeOrSymbol) =>
      byCode(codeFor(codeOrSymbol))?.decimals ?? 2;

  /// The picker's order: [groupCode] first, then [recent] (most recent
  /// first), then [all]. Each code once; unknown recents dropped.
  static List<CurrencyInfo> pickerOrder(String groupCode, List<String> recent) {
    final seen = <String>{};
    final out = <CurrencyInfo>[];
    void add(CurrencyInfo info) {
      if (seen.add(info.code)) out.add(info);
    }

    add(byCode(groupCode) ?? CurrencyInfo(groupCode, groupCode, groupCode));
    for (final code in recent) {
      final info = byCode(code);
      if (info != null) add(info);
    }
    all.forEach(add);
    return out;
  }
}

import '../phone/countries.dart';
import '../utils/currency_catalog.dart';
import 'timezone_countries.dart';

/// A currency the app suggests, and the country it comes from.
class CurrencySuggestion {
  const CurrencySuggestion(this.currency, this.country);

  /// ISO 4217, always one the app supports ([CurrencyCatalog]).
  final String currency;

  /// ISO 3166 ("DE"), or null for the India fallback with no signal.
  final String? country;

  @override
  bool operator ==(Object other) =>
      other is CurrencySuggestion &&
      other.currency == currency &&
      other.country == country;

  @override
  int get hashCode => Object.hash(currency, country);

  @override
  String toString() => 'CurrencySuggestion($currency, $country)';
}

/// Works out a user's home currency without asking for location: from the
/// country of their phone number, the phone's region setting and its time
/// zone (which follows the phone when it travels). Pure; see
/// [currencySuggestionProvider] for where the signals come from.
abstract final class CurrencyDetector {
  static const fallback = CurrencySuggestion('INR', null);

  /// The currency [country] uses, when the app supports it.
  static String? currencyOf(String? country) {
    if (country == null || country.isEmpty) return null;
    final iso = country.toUpperCase();
    for (final c in countries) {
      if (c.iso == iso) {
        return CurrencyCatalog.byCode(c.currency)?.code;
      }
    }
    return null;
  }

  /// The country of an IANA time zone ("Europe/Berlin" → "DE").
  static String? countryOfTimezone(String? timezone) =>
      timezone == null ? null : timezoneCountries[timezone];

  /// The home currency, in this order:
  /// 1. region and time zone agree: the user lives there;
  /// 2. the phone number's country;
  /// 3. the region, then the time zone;
  /// 4. India.
  /// A country whose currency the app can't use is skipped.
  static CurrencySuggestion suggest({
    String? phoneCountry,
    String? regionCountry,
    String? timezoneCountry,
  }) {
    final region = regionCountry?.toUpperCase();
    final tz = timezoneCountry?.toUpperCase();
    final candidates = [
      if (region != null && region == tz) region,
      phoneCountry?.toUpperCase(),
      region,
      tz,
    ];
    for (final country in candidates) {
      final currency = currencyOf(country);
      if (currency != null) return CurrencySuggestion(currency, country);
    }
    return fallback;
  }

  /// The local currency when the phone is in another country than the
  /// user's home currency is from (a trip): for suggesting a group
  /// currency. Null at home or when unsupported.
  static String? tripCurrency({
    required String homeCurrency,
    String? timezoneCountry,
  }) {
    final local = currencyOf(timezoneCountry);
    return local == null || local == homeCurrency ? null : local;
  }
}

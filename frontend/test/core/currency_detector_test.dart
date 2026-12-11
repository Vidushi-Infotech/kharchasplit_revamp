import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/currency/currency_detector.dart';

void main() {
  CurrencySuggestion s(String? phone, String? region, String? tz) =>
      CurrencyDetector.suggest(
        phoneCountry: phone,
        regionCountry: region,
        timezoneCountry: tz,
      );

  test('a German in Germany', () {
    expect(s('DE', 'DE', 'DE'), const CurrencySuggestion('EUR', 'DE'));
  });

  test('an Android phone stuck on en_US still finds Germany by the number', () {
    expect(s('DE', 'US', 'DE'), const CurrencySuggestion('EUR', 'DE'));
  });

  test('an Indian living in Germany (region and time zone agree)', () {
    expect(s('IN', 'DE', 'DE'), const CurrencySuggestion('EUR', 'DE'));
  });

  test('an Indian on a week in Germany stays on rupees', () {
    expect(s('IN', 'IN', 'DE'), const CurrencySuggestion('INR', 'IN'));
  });

  test('unsupported currencies are skipped; nothing known is India', () {
    expect(s('AE', 'AE', 'AE'), CurrencyDetector.fallback);
    expect(s(null, null, null), CurrencyDetector.fallback);
    expect(s('AE', 'GB', null), const CurrencySuggestion('GBP', 'GB'));
  });

  test('Bulgaria, Kosovo and Montenegro are on the euro; Serbia on dinar', () {
    for (final c in ['BG', 'XK', 'ME', 'HR']) {
      expect(CurrencyDetector.currencyOf(c), 'EUR', reason: c);
    }
    expect(CurrencyDetector.currencyOf('RS'), 'RSD');
    expect(CurrencyDetector.currencyOf('CH'), 'CHF');
  });

  test('time zones', () {
    expect(CurrencyDetector.countryOfTimezone('Europe/Berlin'), 'DE');
    expect(CurrencyDetector.countryOfTimezone('Asia/Calcutta'), 'IN');
    expect(CurrencyDetector.countryOfTimezone('Asia/Kolkata'), 'IN');
    expect(CurrencyDetector.countryOfTimezone('Mars/Base'), isNull);
  });

  test('trip currency', () {
    expect(
      CurrencyDetector.tripCurrency(homeCurrency: 'INR', timezoneCountry: 'FR'),
      'EUR',
    );
    expect(
      CurrencyDetector.tripCurrency(homeCurrency: 'EUR', timezoneCountry: 'DE'),
      isNull,
    );
  });
}

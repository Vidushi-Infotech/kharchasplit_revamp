import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/utils/currency_catalog.dart';
import 'package:kharchasplit/core/utils/currency_formatter.dart';
import 'package:kharchasplit/data/expenses/expenses_repository.dart';

void main() {
  setUp(() => CurrencyFormatter.localeOverride = 'en_US');
  tearDown(() => CurrencyFormatter.localeOverride = null);

  test('rupees keep Indian grouping whatever the phone region', () {
    CurrencyFormatter.localeOverride = 'de_DE';
    expect(CurrencyFormatter.format(123456.5), '₹1,23,456.50');
    expect(CurrencyFormatter.format(123456.5, currency: 'INR'), '₹1,23,456.50');
  });

  test('no decimals means no ".00" (old bug)', () {
    expect(CurrencyFormatter.format(1500, decimalPlaces: 0), '₹1,500');
  });

  test('other currencies follow the phone region', () {
    expect(CurrencyFormatter.format(1234.5, currency: 'EUR'), '€1,234.50');
    CurrencyFormatter.localeOverride = 'de_DE';
    expect(CurrencyFormatter.format(1234.5, currency: 'EUR'), '1.234,50 €');
  });

  test('yen, won and króna have no decimals', () {
    expect(CurrencyFormatter.format(1234, currency: 'JPY'), '¥1,234');
    expect(CurrencyFormatter.format(1234, currency: 'KRW'), '₩1,234');
  });

  test('codes become their catalogue symbol', () {
    expect(CurrencyFormatter.symbolFor('SGD'), r'S$');
    expect(CurrencyFormatter.symbolFor('UAH'), '₴');
    expect(CurrencyFormatter.symbolFor('AED'), 'AED');
    expect(CurrencyFormatter.symbolFor('₹'), '₹');
  });

  test('every symbol maps back to its code', () {
    final seen = <String>{};
    for (final c in CurrencyCatalog.all) {
      expect(seen.add(c.symbol), isTrue, reason: 'duplicate ${c.symbol}');
      expect(CurrencyCatalog.codeFor(c.symbol), c.code);
      expect(normalizeCurrencyCode(c.symbol), c.code);
    }
    // A group in SGD used to fall back to INR when sent back.
    expect(normalizeCurrencyCode(r'S$'), 'SGD');
    expect(normalizeCurrencyCode('AED'), 'AED');
  });

  test('the 23 currencies of the store countries are all there', () {
    for (final code in [
      'EUR',
      'INR',
      'USD',
      'GBP',
      'CHF',
      'NOK',
      'SEK',
      'DKK',
      'ISK',
      'PLN',
      'CZK',
      'HUF',
      'RON',
      'TRY',
      'ALL',
      'BAM',
      'BYN',
      'MDL',
      'MKD',
      'RSD',
      'RUB',
      'UAH',
    ]) {
      expect(CurrencyCatalog.byCode(code), isNotNull, reason: code);
    }
  });

  test('compact', () {
    expect(CurrencyFormatter.compact(250000), '₹2.5L');
    expect(CurrencyFormatter.compact(2500000, currency: 'USD'), r'$2.5M');
    expect(CurrencyFormatter.parse('₹1,00,000.50'), 100000.5);
    expect(CurrencyFormatter.parse('€1,234.50'), 1234.5);
  });
}

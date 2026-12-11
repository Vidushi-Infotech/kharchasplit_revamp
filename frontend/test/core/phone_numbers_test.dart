import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/phone/countries.dart';
import 'package:kharchasplit/core/phone/phone_numbers.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

void main() {
  tearDown(() => PhoneNumbers.userCountryForTest = null);

  test('an Indian user: every way of writing their friend has one key', () {
    PhoneNumbers.userCountryForTest = IsoCode.IN;
    for (final n in [
      '+91 98765 43210',
      '98765 43210',
      '098765 43210',
      '0091 9876543210',
    ]) {
      expect(PhoneNumbers.matchKey(n), '919876543210', reason: n);
      expect(PhoneNumbers.normalize(n), '+919876543210', reason: n);
    }
  });

  test('a German user: local contacts get +49, not +91', () {
    PhoneNumbers.userCountryForTest = IsoCode.DE;
    expect(PhoneNumbers.normalize('0151 23456789'), '+4915123456789');
    expect(PhoneNumbers.matchKey('0151 23456789'), '4915123456789');
    // A saved Indian number with its code still stays Indian.
    expect(PhoneNumbers.matchKey('+91 98765 43210'), '919876543210');
  });

  test('a UK number never matches the Indian number with the same last 10', () {
    PhoneNumbers.userCountryForTest = IsoCode.IN;
    expect(
      PhoneNumbers.matchKey('+44 7911 123456'),
      isNot(PhoneNumbers.matchKey('7911123456')),
    );
  });

  test('validation per country', () {
    expect(PhoneNumbers.e164('98765 43210', IsoCode.IN), '+919876543210');
    expect(PhoneNumbers.e164('12345', IsoCode.IN), isNull);
    expect(PhoneNumbers.e164('0151 23456789', IsoCode.DE), '+4915123456789');
    expect(PhoneNumbers.e164('(415) 555-2671', IsoCode.US), '+14155552671');
    // A pasted number with its own code wins over the picked country.
    expect(PhoneNumbers.e164('+44 7911 123456', IsoCode.IN), '+447911123456');
  });

  test('display', () {
    PhoneNumbers.userCountryForTest = IsoCode.IN;
    expect(PhoneNumbers.display('+4915123456789'), startsWith('+49 '));
    expect(PhoneNumbers.display('9876543210'), startsWith('+91 '));
  });

  test('dial codes and flags', () {
    expect(PhoneNumbers.dialCode(IsoCode.IN), '+91');
    expect(PhoneNumbers.dialCode(IsoCode.DE), '+49');
    expect(PhoneNumbers.countryOf(IsoCode.IN).flag, '🇮🇳');
    expect(countries.length, greaterThan(240));
  });
}

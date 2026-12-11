import 'package:flutter/foundation.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import 'countries.dart';

/// Phone numbers from any country.
///
/// The server keeps every number in E.164 ("+4915123456789"). A number
/// typed or saved without a country code (a contact "0151 23456789", a
/// bare "98765 43210") belongs to the [home] country: the signed-in
/// user's own number's country, else the phone's region, else India.
abstract final class PhoneNumbers {
  static const fallback = IsoCode.IN;

  static IsoCode? _userCountry;

  /// Called with the signed-in user's number (null on sign-out).
  static void setUserPhone(String? phone) {
    _userCountry = phone == null || phone.isEmpty
        ? null
        : _tryParse(phone, fallback)?.isoCode;
  }

  /// The country a number without a country code belongs to.
  static IsoCode get home => _userCountry ?? deviceCountry ?? fallback;

  /// The phone's region setting (not its location), when it's a country
  /// we know.
  static IsoCode? get deviceCountry {
    for (final locale in PlatformDispatcher.instance.locales) {
      final iso = isoFor(locale.countryCode);
      if (iso != null) return iso;
    }
    return null;
  }

  static IsoCode? isoFor(String? code) {
    if (code == null || code.length != 2) return null;
    return IsoCode.values.asNameMap()[code.toUpperCase()];
  }

  static Country countryOf(IsoCode iso) => countries.firstWhere(
    (c) => c.iso == iso.name,
    orElse: () => countries.first,
  );

  /// "+49" for Germany.
  static String dialCode(IsoCode iso) =>
      '+${PhoneNumber(isoCode: iso, nsn: '').countryCode}';

  static PhoneNumber? _tryParse(String raw, IsoCode country) {
    final s = raw.trim();
    if (s.replaceAll(RegExp(r'\D'), '').isEmpty) return null;
    try {
      return PhoneNumber.parse(s, callerCountry: country);
    } catch (_) {
      return null;
    }
  }

  /// [raw] as typed in [country] ("0151 2345 6789", or "+49 151…" which
  /// overrides it), or null when it can't be a number there.
  static PhoneNumber? parse(String raw, IsoCode country) =>
      _tryParse(raw, country);

  /// Whether [raw] is a real number in [country]. [strict] checks the
  /// number ranges (sign-up, invites); otherwise only the length, so an
  /// existing account with an unusual number can still sign in.
  static bool isValid(String raw, IsoCode country, {bool strict = true}) {
    final p = _tryParse(raw, country);
    if (p == null) return false;
    return strict ? p.isValid() : p.isValidLength();
  }

  /// E.164 of [raw] typed in [country], or null when it isn't valid there.
  static String? e164(String raw, IsoCode country, {bool strict = true}) {
    final p = _tryParse(raw, country);
    if (p == null) return null;
    final ok = strict ? p.isValid() : p.isValidLength();
    return ok ? p.international : null;
  }

  /// E.164 of any number the app holds (a contact, a typed number, one
  /// from the server). A number without a country code is in [home].
  /// Unparseable input comes back trimmed, as it was.
  static String normalize(String raw) {
    final s = raw.trim();
    final p = _tryParse(s, home);
    return p?.international ?? s;
  }

  /// What two numbers are compared by: the full international number as
  /// digits ("4915123456789"), so +44 7911 123456 never matches the
  /// Indian 7911123456 (the old last-10-digits match did).
  static String matchKey(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final digits = s.replaceAll(RegExp(r'\D'), '');
    if (s.startsWith('+')) return digits;
    if (digits.startsWith('00')) return digits.substring(2);
    final p = _tryParse(s, home);
    return p == null ? digits : p.international.substring(1);
  }

  /// "+49 151 23456789" to show.
  static String display(String raw) {
    final p = _tryParse(raw, home);
    if (p == null) return raw;
    try {
      return p.format();
    } catch (_) {
      return p.international;
    }
  }

  @visibleForTesting
  static set userCountryForTest(IsoCode? iso) => _userCountry = iso;
}

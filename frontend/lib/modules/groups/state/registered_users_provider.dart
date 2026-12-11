import '../../../core/phone/phone_numbers.dart';

/// The key two phone numbers are matched by: the full international
/// number as digits, whatever the formatting (spaces, +91, parens,
/// dashes, a local "0151…" in the user's own country).
String normalizePhone(String raw) => PhoneNumbers.matchKey(raw);

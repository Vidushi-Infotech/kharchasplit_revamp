import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../../../core/currency/currency_detector.dart';
import '../../../core/phone/phone_numbers.dart';
import '../../auth/state/auth_provider.dart';

/// What the phone says about where it is, without asking for location:
/// its region setting ("DE") and its time zone ("Europe/Berlin").
class DeviceSignals {
  const DeviceSignals({this.region, this.timezone});

  final String? region;
  final String? timezone;

  String? get timezoneCountry => CurrencyDetector.countryOfTimezone(timezone);
}

final deviceSignalsProvider = FutureProvider<DeviceSignals>((ref) async {
  String? timezone;
  try {
    timezone = (await FlutterTimezone.getLocalTimezone()).identifier;
  } catch (e) {
    debugPrint('[currency] time zone unavailable: $e');
  }
  return DeviceSignals(
    region: PhoneNumbers.deviceCountry?.name,
    timezone: timezone,
  );
});

/// The home currency the app would pick for the signed-in user (or, before
/// sign-in, for this phone).
final currencySuggestionProvider = FutureProvider<CurrencySuggestion>((
  ref,
) async {
  final phone = ref.watch(authProvider.select((a) => a.user?.phone));
  final device = await ref.watch(deviceSignalsProvider.future);
  final phoneCountry = phone == null || phone.isEmpty
      ? null
      : PhoneNumbers.parse(phone, PhoneNumbers.fallback)?.isoCode.name;
  return CurrencyDetector.suggest(
    phoneCountry: phoneCountry,
    regionCountry: device.region,
    timezoneCountry: device.timezoneCountry,
  );
});

/// The "Use € EUR?" card: the suggestion, while the user has never set
/// their currency and it differs from the one they have (INR).
final currencyPromptProvider = Provider<CurrencySuggestion?>((ref) {
  final user = ref.watch(authProvider.select((a) => a.user));
  if (user == null || user.currencySource != 'default') return null;
  final suggestion = ref.watch(currencySuggestionProvider).value;
  if (suggestion == null || suggestion.currency == user.preferredCurrency) {
    return null;
  }
  return suggestion;
});

/// The currency fields of a profile update.
class CurrencyChoice {
  const CurrencyChoice({
    required this.currency,
    required this.source,
    this.country,
    this.timezone,
  });

  final String currency;
  final String source;
  final String? country;
  final String? timezone;
}

final currencySetupProvider = Provider<CurrencySetup>(CurrencySetup.new);

/// Saving the user's currency choices.
class CurrencySetup {
  CurrencySetup(this._ref);

  final Ref _ref;

  Future<String?> _timezone() async =>
      (await _ref.read(deviceSignalsProvider.future)).timezone;

  /// "Use € EUR" on the card.
  Future<bool> accept(CurrencySuggestion s) async => _ref
      .read(authProvider.notifier)
      .updateProfile(
        preferredCurrency: s.currency,
        currencySource: 'auto',
        countryCode: s.country,
        timezone: await _timezone(),
      );

  /// "Keep ₹" on the card: the current currency becomes their choice, so
  /// the card doesn't come back.
  Future<bool> keep() async {
    final user = _ref.read(authProvider).user;
    if (user == null) return false;
    return _ref
        .read(authProvider.notifier)
        .updateProfile(
          preferredCurrency: user.preferredCurrency,
          currencySource: 'manual',
          timezone: await _timezone(),
        );
  }

  /// The currency fields to save when a new account is set up: [picked]
  /// when the user changed it, else the detected one.
  Future<CurrencyChoice> forSignUp(String? picked) async {
    CurrencySuggestion suggestion;
    String? timezone;
    try {
      suggestion = await _ref.read(currencySuggestionProvider.future);
      timezone = await _timezone();
    } catch (_) {
      suggestion = CurrencyDetector.fallback;
    }
    return CurrencyChoice(
      currency: picked ?? suggestion.currency,
      source: picked == null ? 'auto' : 'manual',
      country: suggestion.country,
      timezone: timezone,
    );
  }

  /// Picked in Account → Currency.
  Future<bool> pick(String code) async => _ref
      .read(authProvider.notifier)
      .updateProfile(
        preferredCurrency: code,
        currencySource: 'manual',
        timezone: await _timezone(),
      );

  /// Once per app start, in the background: records the phone's time zone
  /// when it changed (reminders and summaries go out in it), and settles a
  /// never-set currency the detection agrees with, so nobody is asked
  /// about a currency they already have.
  Future<void> sync() async {
    final auth = _ref.read(authProvider);
    final user = auth.user;
    // Mid sign-up the server wants a name and email with any change.
    if (user == null || auth.needsProfileSetup) return;
    final device = await _ref.read(deviceSignalsProvider.future);
    final suggestion = await _ref.read(currencySuggestionProvider.future);
    final settle =
        user.currencySource == 'default' &&
        suggestion.currency == user.preferredCurrency;
    final tzChanged =
        device.timezone != null && device.timezone != user.timezone;
    if (!settle && !tzChanged) return;
    await _ref
        .read(authProvider.notifier)
        .updateProfile(
          silent: true,
          timezone: tzChanged ? device.timezone : null,
          preferredCurrency: settle ? user.preferredCurrency : null,
          currencySource: settle ? 'auto' : null,
          countryCode: settle ? suggestion.country : null,
        );
  }
}

/// Runs [CurrencySetup.sync] once for each signed-in, set-up user per app
/// start. Listened to from the app root.
final currencySyncProvider = FutureProvider<void>((ref) async {
  final ready = ref.watch(
    authProvider.select(
      (a) => a.user != null && !a.needsProfileSetup ? a.user!.id : null,
    ),
  );
  if (ready == null) return;
  try {
    await ref.read(currencySetupProvider).sync();
  } catch (e) {
    debugPrint('[currency] sync skipped: $e');
  }
});

/// The user's home currency ("INR" before sign-in).
final homeCurrencyProvider = Provider<String>(
  (ref) =>
      ref.watch(authProvider.select((a) => a.user?.preferredCurrency)) ?? 'INR',
);

/// The local currency while the phone is in another country than the home
/// currency's (a trip): suggested for a new group. Null at home.
final tripCurrencyProvider = Provider<({String currency, String? country})?>((
  ref,
) {
  final home = ref.watch(homeCurrencyProvider);
  final device = ref.watch(deviceSignalsProvider).value;
  final local = CurrencyDetector.tripCurrency(
    homeCurrency: home,
    timezoneCountry: device?.timezoneCountry,
  );
  return local == null
      ? null
      : (currency: local, country: device?.timezoneCountry);
});

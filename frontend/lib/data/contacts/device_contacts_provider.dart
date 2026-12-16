import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ContactsPermissionDenied implements Exception {
  const ContactsPermissionDenied();
  @override
  String toString() => 'Contacts permission denied';
}

/// Session-cached device contacts. Build runs once when the provider is first
/// read; subsequent reads return the cached list instantly. Call `refresh()`
/// to force a re-fetch (e.g. from a pull-to-refresh).
///
/// Pre-warm by calling `ref.read(deviceContactsProvider.future)` from any
/// screen that's likely to open the contacts picker — by the time the user
/// taps "Add from contacts", the list is already in memory.
final deviceContactsProvider =
    AsyncNotifierProvider<DeviceContactsNotifier, List<Contact>>(
  DeviceContactsNotifier.new,
  // No automatic retry: a "no" to the permission doesn't change by asking
  // again, and while Riverpod retried (every 0.4s, 0.8s, 1.6s…) the picker
  // sat on its loading skeleton forever instead of saying access is off.
  retry: (_, _) => null,
);

class DeviceContactsNotifier extends AsyncNotifier<List<Contact>> {
  // Asking for the permission, once at a time, and not again by itself
  // after a "no". Several places read the contacts at once (the picker's
  // build and its refresh, the name resolver), which showed the dialog
  // twice; and on Android a "don't ask again" answer comes back without a
  // dialog but pauses and resumes the app, whose resume handler asked
  // again: a loop that ended with the app closing. A refresh the user
  // starts (Retry, pull to refresh) still asks.
  static Future<bool>? _asking;
  static bool _refused = false;
  // Static: Riverpod 3 makes a new notifier on every rebuild, so a field
  // set in refresh() was gone by the time build() ran, and Try again never
  // asked again.
  static bool _userAsked = false;

  Future<bool> _permission({required bool userAsked}) {
    if (_refused && !userAsked) return Future.value(false);
    return _asking ??= FlutterContacts.requestPermission(readonly: true)
        .then((ok) => !(_refused = !ok))
        .whenComplete(() => _asking = null);
  }

  @override
  Future<List<Contact>> build() {
    final userAsked = _userAsked;
    _userAsked = false;
    return _fetch(userAsked: userAsked);
  }

  Future<List<Contact>> _fetch({bool userAsked = false}) async {
    final ok = await _permission(userAsked: userAsked);
    if (!ok) throw const ContactsPermissionDenied();

    // withProperties=true → load phones + emails (we need phones for matching).
    // withThumbnail=false → skip avatar bytes; saves a lot of memory + time.
    return FlutterContacts.getContacts(
      withProperties: true,
      withThumbnail: false,
      sorted: true,
    );
  }

  /// Re-fetches while keeping the current data on screen. `invalidateSelf`
  /// re-runs [build] with refresh semantics (previous value retained,
  /// `isRefreshing == true`), so `.when()` keeps rendering the data branch
  /// instead of dropping to a skeleton. It also disposes and re-registers the
  /// listeners set up in [build], which calling `build()` by hand never did.
  /// A failed fetch lands in [state] rather than being thrown, matching the
  /// old `AsyncValue.guard` behaviour.
  Future<void> refresh() async {
    _userAsked = true;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Already reflected in state.
    }
  }

  /// Like [refresh] but a failure is swallowed entirely — the existing list
  /// stays put and no error state is surfaced. Used to pick up contacts the
  /// user added since the picker was last opened.
  Future<void> silentRefresh() async {
    final next = await AsyncValue.guard(_fetch);
    if (next is AsyncData<List<Contact>>) {
      state = next;
    }
  }
}

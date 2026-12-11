import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/constants/api_config.dart';
import 'package:kharchasplit/core/network/api_client.dart';
import 'package:kharchasplit/core/services/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const signedIn = {
    ApiConfig.accessTokenKey: 'access',
    ApiConfig.refreshTokenKey: 'refresh',
  };

  test('only the server refusing the token ends the session', () {
    for (final status in [400, 401, 403]) {
      expect(refreshRejected(status), isTrue, reason: '$status');
    }
    // No answer, timeouts and server errors keep the session.
    for (final status in [null, 404, 408, 429, 500, 502, 503]) {
      expect(refreshRejected(status), isFalse, reason: '$status');
    }
  });

  test('an app update keeps the user signed in', () async {
    FlutterSecureStorage.setMockInitialValues(Map.of(signedIn));
    // An installed app has preferences (onboarding seen, app mode…).
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
    final tokens = TokenStorage();
    await tokens.forgetSessionOnFreshInstall();
    expect(await tokens.readRefreshToken(), 'refresh');
    // And on every start after that.
    await tokens.forgetSessionOnFreshInstall();
    expect(await tokens.readRefreshToken(), 'refresh');
  });

  test('a reinstall starts signed out (iOS keeps the Keychain)', () async {
    FlutterSecureStorage.setMockInitialValues(Map.of(signedIn));
    SharedPreferences.setMockInitialValues({});
    final tokens = TokenStorage();
    await tokens.forgetSessionOnFreshInstall();
    expect(await tokens.readRefreshToken(), isNull);
    expect(await tokens.readAccessToken(), isNull);
  });

  test('signing in after a fresh install is kept on the next start', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final tokens = TokenStorage();
    await tokens.forgetSessionOnFreshInstall();
    await tokens.saveTokens(accessToken: 'a2', refreshToken: 'r2');
    await tokens.forgetSessionOnFreshInstall();
    expect(await tokens.readRefreshToken(), 'r2');
  });
}

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_config.dart';

class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<String?> readAccessToken() =>
      _storage.read(key: ApiConfig.accessTokenKey);

  Future<String?> readRefreshToken() =>
      _storage.read(key: ApiConfig.refreshTokenKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: ApiConfig.accessTokenKey, value: accessToken);
    await _storage.write(key: ApiConfig.refreshTokenKey, value: refreshToken);
  }

  Future<void> saveUser(Map<String, dynamic> user) =>
      _storage.write(key: ApiConfig.currentUserKey, value: jsonEncode(user));

  Future<Map<String, dynamic>?> readUser() async {
    final raw = await _storage.read(key: ApiConfig.currentUserKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  static const _installedKey = 'app_installed_v1';

  /// Signed in until the user signs out — through app updates — but a
  /// reinstall starts signed out. Android deletes the saved session with
  /// the app; iOS keeps Keychain items after an app is deleted, so a
  /// reinstall came back signed in. App preferences are deleted with the
  /// app on both: none at all (and no marker) means a fresh install, so
  /// any session left from before is forgotten. An update keeps the
  /// preferences, so it never signs anyone out. Run before anything reads
  /// the session. Never throws.
  Future<void> forgetSessionOnFreshInstall([SharedPreferences? prefs]) async {
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      if (p.getBool(_installedKey) == true) return;
      if (p.getKeys().isEmpty) await clear();
      await p.setBool(_installedKey, true);
    } catch (_) {
      // Better a kept session than a startup crash.
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: ApiConfig.accessTokenKey);
    await _storage.delete(key: ApiConfig.refreshTokenKey);
    await _storage.delete(key: ApiConfig.currentUserKey);
  }
}

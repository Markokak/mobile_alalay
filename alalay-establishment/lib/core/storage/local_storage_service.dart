import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence. Secrets (the session token, the key that matches an
/// unconfirmed save to its card) go to the platform keystore through
/// [FlutterSecureStorage]; everything else to [SharedPreferences].
class LocalStorageService {
  LocalStorageService(this._prefs, this._secure);

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const _tokenKey = 'auth.token';

  // --- secure -----------------------------------------------------------------

  Future<String?> readSessionToken() => _secure.read(key: _tokenKey);

  Future<void> writeSessionToken(String token) =>
      _secure.write(key: _tokenKey, value: token);

  /// Only the token: other secrets stay, so a save that was not confirmed
  /// before the session ended can still be finished after signing in again.
  Future<void> clearSessionToken() => _secure.delete(key: _tokenKey);

  Future<String?> readSecret(String key) => _secure.read(key: key);

  Future<void> writeSecret(String key, String value) =>
      _secure.write(key: key, value: value);

  // --- preferences ------------------------------------------------------------

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  bool? getBool(String key) => _prefs.getBool(key);

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  int? getInt(String key) => _prefs.getInt(key);

  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  Future<void> remove(String key) => _prefs.remove(key);

  Object? getJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> setJson(String key, Object? value) =>
      _prefs.setString(key, jsonEncode(value));

  /// Removes every preference whose key starts with [prefix].
  Future<void> removeWhere(String prefix) async {
    for (final key in _prefs.getKeys().where((k) => k.startsWith(prefix))) {
      await _prefs.remove(key);
    }
  }
}

/// Overridden in `main()` with an instance built from preloaded preferences.
final localStorageProvider = Provider<LocalStorageService>(
  (ref) => throw UnimplementedError('localStorageProvider must be overridden'),
);

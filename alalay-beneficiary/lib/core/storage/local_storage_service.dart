import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence. Secrets (the session token, the QR text, a remembered
/// ID number) go to the platform keystore through [FlutterSecureStorage];
/// everything else (masked data and settings only) to [SharedPreferences].
class LocalStorageService {
  LocalStorageService(this._prefs, this._secure);

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const _tokenKey = 'auth.token';

  // --- secure -----------------------------------------------------------------

  Future<String?> readSessionToken() => _secure.read(key: _tokenKey);

  Future<void> writeSessionToken(String token) =>
      _secure.write(key: _tokenKey, value: token);

  /// Text of the cardholder's own QR code (`GET /beneficiary/card-qr`). Kept
  /// in secure storage so the QR can be shown offline at the counter.
  static const _cardQrKey = 'card.qrPayload';

  Future<String?> readCardQr() => _secure.read(key: _cardQrKey);

  Future<void> writeCardQr(String payload) =>
      _secure.write(key: _cardQrKey, value: payload);

  /// ID number saved by "Remember my ID number" on the login screen. Never
  /// the password.
  static const _rememberedIdKey = 'login.rememberedId';

  Future<String?> readRememberedId() => _secure.read(key: _rememberedIdKey);

  Future<void> writeRememberedId(String idNumber) =>
      _secure.write(key: _rememberedIdKey, value: idNumber);

  Future<void> deleteRememberedId() => _secure.delete(key: _rememberedIdKey);

  /// Deletes everything in secure storage (session token, QR text). The
  /// remembered ID number is kept unless [includeRememberedId] is set, so
  /// "Remember my ID number" still works after signing out.
  Future<void> clearSecure({bool includeRememberedId = false}) async {
    final remembered = includeRememberedId ? null : await readRememberedId();
    await _secure.deleteAll();
    if (remembered != null) await writeRememberedId(remembered);
  }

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

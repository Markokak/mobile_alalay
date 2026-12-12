import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/auth_session.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

  static const _sessionKey = 'auth.session';
  static const _rememberKey = 'auth.rememberMe';

  /// Signs in and persists the session.
  ///
  /// While [AppConfig.authBypassEnabled] is true, any non-empty username and
  /// password are accepted without contacting the backend. Switching to the
  /// real endpoint only needs that flag set to false.
  Future<AuthSession> login({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    final AuthSession session;
    final String token;

    if (AppConfig.authBypassEnabled) {
      // TEMP-BYPASS: no credential check. Remove with the flag.
      token = 'local-${_randomToken()}';
      session = AuthSession(
        establishment: Establishment.provisional(username),
        username: username.trim(),
        provisional: true,
      );
    } else {
      final data = await _api.post<Map<String, dynamic>>(
        '/auth/login',
        body: {'username': username.trim(), 'password': password},
      );
      token = data['token'] as String;
      session = AuthSession(
        establishment: Establishment.fromJson(
          data['establishment'] as Map<String, dynamic>,
        ),
        username: username.trim(),
        provisional: false,
      );
    }

    await _storage.writeSessionToken(token);
    await _storage.setJson(_sessionKey, session.toJson());
    await _storage.setBool(_rememberKey, rememberMe);
    return session;
  }

  /// Restores the session saved at last login. Sessions created without
  /// "Remember me" are cleared at app start.
  Future<AuthSession?> restore() async {
    final remember = _storage.getBool(_rememberKey) ?? false;
    final token = await _storage.readSessionToken();
    final json = _storage.getJson(_sessionKey);
    if (!remember || token == null || json is! Map<String, dynamic>) {
      await clear();
      return null;
    }
    try {
      return AuthSession.fromJson(json);
    } on Object {
      await clear();
      return null;
    }
  }

  Future<void> logout() async {
    if (!AppConfig.authBypassEnabled) {
      try {
        await _api.post<void>('/auth/logout');
      } on Object {
        // Local sign-out still happens if the server cannot be reached.
      }
    }
    await clear();
  }

  /// Removes the token, session and cashier selection.
  Future<void> clear() async {
    await _storage.clearSecure();
    await _storage.remove(_sessionKey);
    await _storage.remove(_rememberKey);
    // PIN lockout state is kept on purpose so signing out cannot reset it.
    await _storage.removeWhere('cashier.current.');
  }

  static String _randomToken() {
    final r = Random.secure();
    return List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

/// Session restored before `runApp`. Overridden in `main()`.
final initialSessionProvider = Provider<AuthSession?>((ref) => null);

class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => ref.read(initialSessionProvider);

  Future<void> login({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    state = await ref
        .read(authRepositoryProvider)
        .login(username: username, password: password, rememberMe: rememberMe);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = null;
  }

  /// Called by the HTTP client on a 401 response.
  Future<void> handleUnauthorized() async {
    final current = state;
    // A provisional (bypass) token is never accepted by the backend; ending
    // the session on every 401 would make the app unusable until login is
    // wired to the real endpoint.
    if (current == null || current.provisional) return;
    await ref.read(authRepositoryProvider).clear();
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

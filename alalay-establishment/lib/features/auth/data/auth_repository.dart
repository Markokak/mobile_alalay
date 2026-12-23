import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/auth_session.dart';

/// Keys that start with this hold the cashier on duty (see
/// `current_cashier.dart`). Signing out removes them all.
const cashierKeyPrefix = 'cashier';

class AuthRepository {
  AuthRepository(this._api, this._storage, {bool? demoMode})
    : _demoMode = demoMode ?? AppConfig.demoMode;

  final ApiClient _api;
  final LocalStorageService _storage;
  final bool _demoMode;

  static const _sessionKey = 'auth.session';
  static const _rememberKey = 'auth.rememberMe';

  /// Signs in with `POST /auth/login` and persists the session.
  ///
  /// While the server runs with `ALLOW_BYPASS_AUTH=true` it accepts any
  /// non-empty username and password and still issues a real token.
  Future<AuthSession> login({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    if (_demoMode) {
      final normalizedUsername = username.trim();
      if (normalizedUsername.isEmpty || password.isEmpty) {
        throw ArgumentError('A username and password are required.');
      }
      const establishment = Establishment(
        id: 'demo-establishment',
        name: 'SAMPLE Botika Demo',
        branch: 'Commonwealth',
        branchCode: 'DEMO-01',
        businessType: BusinessType.pharmacy,
      );
      final session = AuthSession(
        establishment: establishment,
        username: normalizedUsername,
        provisional: true,
        expiresAt: DateTime.utc(2099),
      );
      await _storage.writeSessionToken('alalay-demo-establishment');
      await _storage.setJson(_sessionKey, session.toJson());
      await _storage.setBool(_rememberKey, rememberMe);
      return session;
    }
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'username': username.trim(), 'password': password},
    );
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException(
        ApiErrorType.server,
        message: 'The server did not return a session.',
      );
    }
    final session = AuthSession(
      establishment: Establishment.fromJson(
        data['establishment'] as Map<String, dynamic>,
      ),
      username: username.trim(),
      provisional: data['authMode'] == 'bypass',
      expiresAt: DateTime.tryParse(data['expiresAt'] as String? ?? ''),
    );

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
      final session = AuthSession.fromJson(json);
      if (session.isExpired) {
        await clear();
        return null;
      }
      return session;
    } on Object {
      await clear();
      return null;
    }
  }

  /// Session tokens are stateless JWTs: signing out removes them from the
  /// device. They expire on the server after `JWT_EXPIRES_IN`.
  Future<void> logout() => clear();

  /// Removes the token, session and the name of the cashier on duty. Saves
  /// the server has not confirmed stay (see `PendingSaveStore`).
  Future<void> clear() async {
    await _storage.clearSessionToken();
    await _storage.remove(_sessionKey);
    await _storage.remove(_rememberKey);
    await _storage.removeWhere(cashierKeyPrefix);
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
    demoMode: ref.watch(demoModeProvider),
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
    if (state == null) return;
    await ref.read(authRepositoryProvider).clear();
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

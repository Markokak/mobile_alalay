import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/parse.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../profile/data/profile_repository.dart';
import '../domain/beneficiary_session.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage, {bool? demoMode})
    : _demoMode = demoMode ?? AppConfig.demoMode;

  final ApiClient _api;
  final LocalStorageService _storage;
  final bool _demoMode;

  static const _sessionKey = 'auth.session';
  static const _signedOutKey = 'auth.signedOut';

  /// First step of activation: `POST /auth/activation/check`. The server says
  /// only whether the scanned card can be used, nothing about the person.
  Future<void> checkCard(String idNumber) => _api.post<dynamic>(
    '/auth/activation/check',
    body: {'idNumber': idNumber},
  );

  /// Signs into the local sample account without contacting the API.
  Future<AuthSession> demoLogin({
    required String username,
    required String password,
  }) async {
    if (!_demoMode) {
      throw StateError('Demo login is only available in demo mode.');
    }
    if (username.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('A username and password are required.');
    }
    await signOut();
    await _storage.writeSessionToken('alalay-demo-beneficiary');
    return _save(AuthSession.pinAccepted());
  }

  /// Last step: `POST /auth/activation` records the consent, sets the PIN and
  /// signs in this phone. Nothing from an account used here before stays.
  Future<AuthSession> activate({
    required String idNumber,
    required bool consent,
    required String pin,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/activation',
      body: {'idNumber': idNumber, 'consent': consent, 'pin': pin},
    );
    final answer = parseResponse(() => ActivationResponse.fromJson(data));
    await signOut();
    await _storage.writeSessionToken(answer.token);
    await ProfileRepository.cacheProfile(
      JsonCache(_storage),
      answer.cardholder,
    );
    return _save(AuthSession.pinAccepted());
  }

  /// `POST /beneficiary/pin`: the server checks the PIN.
  Future<AuthSession> enterPin(String pin) async {
    await _api.post<dynamic>('/beneficiary/pin', body: {'pin': pin});
    return _save(AuthSession.pinAccepted());
  }

  /// The server asks for the PIN.
  Future<AuthSession> markPinDue() =>
      _save(AuthSession(pinDueAt: DateTime.now().toUtc()));

  Future<AuthSession> _save(AuthSession session) async {
    await _storage.setJson(_sessionKey, session.toJson());
    return session;
  }

  /// The saved session, or null. One from an app version without a PIN cannot
  /// be used: the card is scanned again.
  Future<AuthSession?> restore() async {
    if (await _storage.readSessionToken() == null) {
      // Also removes what an older version kept after logging out.
      await signOut(signedOutReason);
      return null;
    }
    try {
      return AuthSession.fromJson(
        _storage.getJson(_sessionKey)! as Map<String, dynamic>,
      );
    } on Object {
      await signOut(SignedOutReason.ended);
      return null;
    }
  }

  /// Why the phone was signed out. Null before the first activation and after
  /// the cardholder logged out.
  SignedOutReason? get signedOutReason =>
      SignedOutReason.values.asNameMap()[_storage.getString(_signedOutKey)];

  /// Removes everything about the cardholder from the phone, cached lists
  /// included. Settings stay.
  Future<void> signOut([SignedOutReason? reason]) async {
    await _storage.clearSecure();
    await _storage.remove(_sessionKey);
    await JsonCache(_storage).clear();
    if (reason == null) {
      await _storage.remove(_signedOutKey);
    } else {
      await _storage.setString(_signedOutKey, reason.name);
    }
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

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> activate({
    required String idNumber,
    required bool consent,
    required String pin,
  }) async {
    state = await _repository.activate(
      idNumber: idNumber,
      consent: consent,
      pin: pin,
    );
  }

  Future<void> demoLogin({
    required String username,
    required String password,
  }) async {
    state = await _repository.demoLogin(username: username, password: password);
  }

  Future<void> enterPin(String pin) async {
    state = await _repository.enterPin(pin);
  }

  Future<void> logout() async {
    await _repository.signOut();
    state = null;
  }

  /// Called by the HTTP client for an answer that ends the session or asks
  /// for the PIN. Several requests can fail for the same reason: only the
  /// first one changes anything.
  Future<void> handleAuthError(ApiException error) async {
    final session = state;
    if (session == null) return;
    if (error.asksForPin) {
      if (!session.pinDue()) state = await _repository.markPinDue();
    } else {
      await _repository.signOut(SignedOutReason.of(error));
      state = null;
    }
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

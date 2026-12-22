import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/parse.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/manila_time.dart';
import '../../profile/data/profile_repository.dart';
import '../domain/beneficiary_session.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

  static const _sessionKey = 'auth.session';

  static String normalizeIdNumber(String raw) => raw.trim().toUpperCase();

  /// First-time activation: `POST /auth/claim`. The server matches the ID
  /// number and birthdate against the registry and creates the account.
  Future<LoginResponse> claim({
    required String idNumber,
    required DateTime birthdate,
    required String password,
    required bool consent,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/claim',
      body: {
        'idNumber': normalizeIdNumber(idNumber),
        'birthdate': ManilaTime.queryDate(birthdate),
        'password': password,
        'consent': consent,
      },
    );
    return _store(data);
  }

  /// `POST /auth/beneficiary/login`. After a successful login,
  /// [rememberId] true keeps the ID number on the phone (secure storage) for
  /// the next login, false forgets it, and null leaves it as it is. The
  /// password is never kept.
  Future<LoginResponse> login({
    required String idNumber,
    required String password,
    bool? rememberId,
  }) async {
    final normalized = normalizeIdNumber(idNumber);
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/beneficiary/login',
      body: {'idNumber': normalized, 'password': password},
    );
    final login = await _store(data);
    if (rememberId == true) {
      await _storage.writeRememberedId(normalized);
    } else if (rememberId == false) {
      await _storage.deleteRememberedId();
    }
    return login;
  }

  /// ID number saved by "Remember my ID number", or null.
  Future<String?> rememberedIdNumber() => _storage.readRememberedId();

  Future<void> forgetIdNumber() => _storage.deleteRememberedId();

  Future<LoginResponse> _store(Map<String, dynamic> data) async {
    final login = parseResponse(() => LoginResponse.fromJson(data));
    await _storage.writeSessionToken(login.token);
    await _storage.setJson(_sessionKey, AuthSession.fromLogin(login).toJson());
    await ProfileRepository.cacheProfile(JsonCache(_storage), login.cardholder);
    return login;
  }

  /// The saved session, or null when there is none or it has expired.
  Future<AuthSession?> restore({DateTime? now}) async {
    final token = await _storage.readSessionToken();
    final json = _storage.getJson(_sessionKey);
    if (token == null || json is! Map<String, dynamic>) {
      await clear();
      return null;
    }
    try {
      final session = AuthSession.fromJson(json);
      if (session.isExpired(now)) {
        await clear();
        return null;
      }
      return session;
    } on Object {
      await clear();
      return null;
    }
  }

  /// Tokens are stateless JWTs: signing out removes everything from the
  /// device, including the QR text and cached lists. Settings and a
  /// remembered ID number (Remember me) stay.
  Future<void> clear() async {
    await _storage.clearSecure();
    await _storage.remove(_sessionKey);
    await JsonCache(_storage).clear();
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
    required String idNumber,
    required String password,
    bool? rememberId,
  }) async {
    final login = await ref
        .read(authRepositoryProvider)
        .login(idNumber: idNumber, password: password, rememberId: rememberId);
    state = AuthSession.fromLogin(login);
  }

  Future<void> claim({
    required String idNumber,
    required DateTime birthdate,
    required String password,
    required bool consent,
  }) async {
    final login = await ref
        .read(authRepositoryProvider)
        .claim(
          idNumber: idNumber,
          birthdate: birthdate,
          password: password,
          consent: consent,
        );
    state = AuthSession.fromLogin(login);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).clear();
    state = null;
  }

  /// Called by the HTTP client on a 401 that means the session ended.
  Future<void> handleUnauthorized() async {
    if (state == null) return;
    await ref.read(authRepositoryProvider).clear();
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

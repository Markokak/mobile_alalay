import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/cached.dart';
import '../../../core/network/parse.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/bnpc_week.dart';
import '../domain/cardholder_profile.dart';

class ProfileRepository {
  ProfileRepository(this._api, this._storage) : _cache = JsonCache(_storage);

  final ApiClient _api;
  final LocalStorageService _storage;
  final JsonCache _cache;

  static const _profileKey = 'profile';
  static const _bnpcKey = 'bnpc';

  static Future<DateTime> cacheProfile(
    JsonCache cache,
    CardholderProfile profile,
  ) => cache.write(_profileKey, profile.toJson());

  /// `GET /beneficiary/profile`.
  Future<Cached<CardholderProfile>> fetchProfile() async {
    final data = await _api.get<Map<String, dynamic>>('/beneficiary/profile');
    final profile = parseResponse(
      () => ProfileResponse.fromJson(data).cardholder,
    );
    return Cached(profile, savedAt: await cacheProfile(_cache, profile));
  }

  Cached<CardholderProfile>? cachedProfile() =>
      _cache.read(_profileKey, CardholderProfile.fromJson);

  /// `GET /beneficiary/bnpc-usage`.
  Future<Cached<BnpcWeek>> fetchBnpcUsage() async {
    final data = await _api.get<Map<String, dynamic>>(
      '/beneficiary/bnpc-usage',
    );
    final week = parseResponse(() => BnpcWeek.fromJson(data));
    return Cached(week, savedAt: await _cache.write(_bnpcKey, week.toJson()));
  }

  Cached<BnpcWeek>? cachedBnpcUsage() =>
      _cache.read(_bnpcKey, BnpcWeek.fromJson);

  /// `GET /beneficiary/card-qr`: the text for the holder's own QR code. Kept
  /// in secure storage for offline use.
  Future<String> fetchCardQr() async {
    final data = await _api.get<Map<String, dynamic>>('/beneficiary/card-qr');
    final payload = parseResponse(() {
      final value = data['qrPayload'];
      if (value is! String || value.trim().isEmpty) {
        throw const FormatException('Missing qrPayload');
      }
      return value.trim();
    });
    await _storage.writeCardQr(payload);
    return payload;
  }

  Future<String?> cachedCardQr() => _storage.readCardQr();
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

/// Shows the cached value at once (if any) and refreshes from the server in
/// the background. A failed refresh keeps the cached value and marks it
/// stale.
abstract class CachedValueNotifier<T> extends AsyncNotifier<Cached<T>?> {
  Cached<T>? readCache();
  Future<Cached<T>> fetch();

  @override
  Future<Cached<T>?> build() async {
    if (ref.watch(authSessionProvider) == null) return null;
    final cached = readCache();
    if (cached != null) {
      unawaited(refresh());
      return cached;
    }
    return fetch();
  }

  Future<void> refresh() async {
    try {
      final fresh = await fetch();
      if (ref.mounted) state = AsyncData(fresh);
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      final current = state.value ?? readCache();
      state = current != null
          ? AsyncData(current.withError(e))
          : AsyncError(e, StackTrace.current);
    }
  }
}

class ProfileNotifier extends CachedValueNotifier<CardholderProfile> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  Cached<CardholderProfile>? readCache() => _repo.cachedProfile();

  @override
  Future<Cached<CardholderProfile>> fetch() => _repo.fetchProfile();
}

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, Cached<CardholderProfile>?>(
      ProfileNotifier.new,
    );

class BnpcUsageNotifier extends CachedValueNotifier<BnpcWeek> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  Cached<BnpcWeek>? readCache() => _repo.cachedBnpcUsage();

  @override
  Future<Cached<BnpcWeek>> fetch() => _repo.fetchBnpcUsage();
}

final bnpcUsageProvider =
    AsyncNotifierProvider<BnpcUsageNotifier, Cached<BnpcWeek>?>(
      BnpcUsageNotifier.new,
    );

/// QR text for the holder's card. Cached copy first so it shows offline.
class CardQrNotifier extends AsyncNotifier<String?> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  Future<String?> build() async {
    if (ref.watch(authSessionProvider) == null) return null;
    final cached = await _repo.cachedCardQr();
    if (cached != null) {
      unawaited(refresh());
      return cached;
    }
    return _repo.fetchCardQr();
  }

  Future<void> refresh() async {
    try {
      final fresh = await _repo.fetchCardQr();
      if (ref.mounted) state = AsyncData(fresh);
    } on ApiException catch (e) {
      // Keep the cached QR; it stays valid while the card does.
      if (ref.mounted && state.value == null) {
        state = AsyncError(e, StackTrace.current);
      }
    }
  }
}

final cardQrProvider = AsyncNotifierProvider<CardQrNotifier, String?>(
  CardQrNotifier.new,
);

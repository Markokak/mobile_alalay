import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/network/cached_value_notifier.dart';
import '../../../core/network/parse.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/bnpc_week.dart';
import '../domain/cardholder_profile.dart';

class ProfileRepository {
  ProfileRepository(this._api, LocalStorageService storage)
    : _cache = JsonCache(storage);

  final ApiClient _api;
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
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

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

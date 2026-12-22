import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/network/cached_value_notifier.dart';
import '../../../core/network/page_result.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/parse.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/announcement.dart';

class AnnouncementsRepository {
  AnnouncementsRepository(this._api, LocalStorageService storage)
    : _cache = JsonCache(storage);

  final ApiClient _api;
  final JsonCache _cache;

  static const _firstPageKey = 'announcements.page1';
  static const _recentKey = 'announcements.recent';

  /// `GET /announcements?page&limit`: only those for the cardholder's card
  /// type and barangay (filtered by the server). The first page at the
  /// normal page size is cached for offline use.
  Future<PageResult<Announcement>> fetchPage({
    required int page,
    int limit = AppConfig.announcementsPageSize,
  }) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/announcements',
      query: {'page': page, 'limit': limit},
    );
    final result = parseResponse(
      () => PageResult.fromJson(data, Announcement.fromJson),
    );
    if (page == 1 && limit == AppConfig.announcementsPageSize) {
      await _cache.write(_firstPageKey, {
        'items': result.items.map((a) => a.toJson()).toList(),
        'page': result.page,
        'limit': result.limit,
        'total': result.total,
      });
    }
    return result;
  }

  Cached<PageResult<Announcement>>? cachedFirstPage() => _cache.read(
    _firstPageKey,
    (json) => PageResult.fromJson(json, Announcement.fromJson),
  );

  /// The latest announcements for Home, kept for offline viewing.
  Future<Cached<List<Announcement>>> fetchRecent({
    int count = AppConfig.homeRecentCount,
  }) async {
    final result = await fetchPage(page: 1, limit: count);
    final savedAt = await _cache.write(_recentKey, {
      'items': result.items.map((a) => a.toJson()).toList(),
    });
    return Cached(result.items, savedAt: savedAt);
  }

  Cached<List<Announcement>>? cachedRecent() => _cache.read(
    _recentKey,
    (json) => (json['items'] as List)
        .whereType<Map<String, dynamic>>()
        .map(Announcement.fromJson)
        .toList(growable: false),
  );
}

final announcementsRepositoryProvider = Provider<AnnouncementsRepository>(
  (ref) => AnnouncementsRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

class AnnouncementsNotifier extends PagedNotifier<Announcement> {
  AnnouncementsRepository get _repo =>
      ref.read(announcementsRepositoryProvider);

  @override
  bool get enabled => ref.watch(authSessionProvider) != null;

  @override
  int get pageSize => AppConfig.announcementsPageSize;

  @override
  Future<PageResult<Announcement>> fetchPage(int page, int limit) =>
      _repo.fetchPage(page: page, limit: limit);

  @override
  Cached<PageResult<Announcement>>? cachedFirstPage() =>
      _repo.cachedFirstPage();

  @override
  String keyOf(Announcement item) => item.id;
}

final announcementsProvider =
    AsyncNotifierProvider<AnnouncementsNotifier, PagedState<Announcement>>(
      AnnouncementsNotifier.new,
    );

/// The latest announcements for Home.
class RecentAnnouncementsNotifier
    extends CachedValueNotifier<List<Announcement>> {
  AnnouncementsRepository get _repo =>
      ref.read(announcementsRepositoryProvider);

  @override
  Cached<List<Announcement>>? readCache() => _repo.cachedRecent();

  @override
  Future<Cached<List<Announcement>>> fetch() => _repo.fetchRecent();
}

final recentAnnouncementsProvider =
    AsyncNotifierProvider<
      RecentAnnouncementsNotifier,
      Cached<List<Announcement>>?
    >(RecentAnnouncementsNotifier.new);

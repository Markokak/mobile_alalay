import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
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

  /// `GET /announcements?page&limit`: only those for the cardholder's card
  /// type and barangay (filtered by the server).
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
    if (page == 1) {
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
  Future<PageResult<Announcement>> fetchPage(int page) =>
      _repo.fetchPage(page: page);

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

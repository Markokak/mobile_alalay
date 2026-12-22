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
import '../domain/business_type.dart';
import '../domain/participating_establishment.dart';

/// Search on the Participating stores screen.
class EstablishmentsFilter {
  const EstablishmentsFilter({this.query = '', this.businessType});

  /// Part of the store name, any case (the server matches it).
  final String query;
  final BusinessType? businessType;

  bool get isEmpty => query.trim().isEmpty && businessType == null;

  EstablishmentsFilter withQuery(String query) =>
      EstablishmentsFilter(query: query, businessType: businessType);

  EstablishmentsFilter withBusinessType(BusinessType? type) =>
      EstablishmentsFilter(query: query, businessType: type);

  Map<String, dynamic> toQuery() => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (businessType != null) 'businessType': businessType!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is EstablishmentsFilter &&
      other.query == query &&
      other.businessType == businessType;

  @override
  int get hashCode => Object.hash(query, businessType);
}

class EstablishmentsRepository {
  EstablishmentsRepository(this._api, LocalStorageService storage)
    : _cache = JsonCache(storage);

  final ApiClient _api;
  final JsonCache _cache;

  static const _firstPageKey = 'establishments.page1';

  /// `GET /beneficiary/establishments?q&businessType&page&limit`: active
  /// stores only, sorted by name. The unfiltered first page is cached for
  /// offline viewing.
  Future<PageResult<ParticipatingEstablishment>> fetchPage({
    required int page,
    EstablishmentsFilter filter = const EstablishmentsFilter(),
    int limit = AppConfig.establishmentsPageSize,
  }) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/beneficiary/establishments',
      query: {'page': page, 'limit': limit, ...filter.toQuery()},
    );
    final result = parseResponse(
      () => PageResult.fromJson(data, ParticipatingEstablishment.fromJson),
    );
    if (page == 1 &&
        filter.isEmpty &&
        limit == AppConfig.establishmentsPageSize) {
      await _cache.write(_firstPageKey, {
        'items': result.items.map((e) => e.toJson()).toList(),
        'page': result.page,
        'limit': result.limit,
        'total': result.total,
      });
    }
    return result;
  }

  Cached<PageResult<ParticipatingEstablishment>>? cachedFirstPage() =>
      _cache.read(
        _firstPageKey,
        (json) =>
            PageResult.fromJson(json, ParticipatingEstablishment.fromJson),
      );
}

final establishmentsRepositoryProvider = Provider<EstablishmentsRepository>(
  (ref) => EstablishmentsRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

class EstablishmentsFilterNotifier extends Notifier<EstablishmentsFilter> {
  @override
  EstablishmentsFilter build() {
    ref.watch(authSessionProvider);
    return const EstablishmentsFilter();
  }

  void set(EstablishmentsFilter filter) => state = filter;
}

final establishmentsFilterProvider =
    NotifierProvider<EstablishmentsFilterNotifier, EstablishmentsFilter>(
      EstablishmentsFilterNotifier.new,
    );

class EstablishmentsNotifier extends PagedNotifier<ParticipatingEstablishment> {
  EstablishmentsRepository get _repo =>
      ref.read(establishmentsRepositoryProvider);

  EstablishmentsFilter get _filter => ref.read(establishmentsFilterProvider);

  @override
  Future<PagedState<ParticipatingEstablishment>> build() {
    // A new search reloads the list from page 1.
    ref.watch(establishmentsFilterProvider);
    return super.build();
  }

  @override
  bool get enabled => ref.watch(authSessionProvider) != null;

  @override
  int get pageSize => AppConfig.establishmentsPageSize;

  @override
  Future<PageResult<ParticipatingEstablishment>> fetchPage(
    int page,
    int limit,
  ) => _repo.fetchPage(page: page, filter: _filter, limit: limit);

  @override
  Cached<PageResult<ParticipatingEstablishment>>? cachedFirstPage() =>
      _filter.isEmpty ? _repo.cachedFirstPage() : null;

  @override
  String keyOf(ParticipatingEstablishment item) => item.key;
}

final establishmentsProvider =
    AsyncNotifierProvider<
      EstablishmentsNotifier,
      PagedState<ParticipatingEstablishment>
    >(EstablishmentsNotifier.new);

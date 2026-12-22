import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/network/page_result.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/parse.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/manila_time.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/beneficiary_transaction.dart';

/// Date range picked in History. Both ends are calendar dates, inclusive.
class HistoryFilter {
  const HistoryFilter({this.from, this.to});

  final DateTime? from;
  final DateTime? to;

  bool get isEmpty => from == null && to == null;
}

class TransactionsRepository {
  TransactionsRepository(this._api, LocalStorageService storage)
    : _cache = JsonCache(storage);

  final ApiClient _api;
  final JsonCache _cache;

  static const _firstPageKey = 'transactions.page1';

  /// `GET /beneficiary/transactions?from&to&page&limit`. `from` and `to` are
  /// sent as `YYYY-MM-DD`, which the server reads as whole Manila days
  /// (`to` included). The unfiltered first page is cached for offline use.
  Future<PageResult<BeneficiaryTransaction>> fetchPage({
    required int page,
    HistoryFilter filter = const HistoryFilter(),
    int limit = AppConfig.transactionsPageSize,
  }) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/beneficiary/transactions',
      query: {
        'page': page,
        'limit': limit,
        if (filter.from != null) 'from': ManilaTime.queryDate(filter.from!),
        if (filter.to != null) 'to': ManilaTime.queryDate(filter.to!),
      },
    );
    final result = parseResponse(
      () => PageResult.fromJson(data, BeneficiaryTransaction.fromJson),
    );
    if (page == 1 && filter.isEmpty) {
      await _cache.write(_firstPageKey, {
        'items': result.items.map((t) => t.toJson()).toList(),
        'page': result.page,
        'limit': result.limit,
        'total': result.total,
      });
    }
    return result;
  }

  Cached<PageResult<BeneficiaryTransaction>>? cachedFirstPage() => _cache.read(
    _firstPageKey,
    (json) => PageResult.fromJson(json, BeneficiaryTransaction.fromJson),
  );
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

class HistoryFilterNotifier extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() {
    ref.watch(authSessionProvider);
    return const HistoryFilter();
  }

  void set(HistoryFilter filter) => state = filter;

  void clear() => state = const HistoryFilter();
}

final historyFilterProvider =
    NotifierProvider<HistoryFilterNotifier, HistoryFilter>(
      HistoryFilterNotifier.new,
    );

class HistoryNotifier extends PagedNotifier<BeneficiaryTransaction> {
  TransactionsRepository get _repo => ref.read(transactionsRepositoryProvider);

  HistoryFilter get _filter => ref.read(historyFilterProvider);

  @override
  Future<PagedState<BeneficiaryTransaction>> build() {
    // A new date range reloads the list from page 1.
    ref.watch(historyFilterProvider);
    return super.build();
  }

  @override
  bool get enabled => ref.watch(authSessionProvider) != null;

  @override
  Future<PageResult<BeneficiaryTransaction>> fetchPage(int page) =>
      _repo.fetchPage(page: page, filter: _filter);

  @override
  Cached<PageResult<BeneficiaryTransaction>>? cachedFirstPage() =>
      _filter.isEmpty ? _repo.cachedFirstPage() : null;

  @override
  String keyOf(BeneficiaryTransaction item) => item.id;
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, PagedState<BeneficiaryTransaction>>(
      HistoryNotifier.new,
    );

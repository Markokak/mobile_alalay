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
import '../../../core/utils/manila_time.dart';
import '../../auth/data/auth_repository.dart';
import '../../establishments/domain/business_type.dart';
import '../domain/beneficiary_transaction.dart';
import '../domain/savings_summary.dart';

/// History filters the server applies: dates (calendar dates, both
/// inclusive, read as whole Manila days), discount type and store type.
class HistoryFilter {
  const HistoryFilter({
    this.from,
    this.to,
    this.discountType,
    this.businessType,
  });

  final DateTime? from;
  final DateTime? to;
  final DiscountType? discountType;
  final BusinessType? businessType;

  bool get isEmpty =>
      from == null &&
      to == null &&
      discountType == null &&
      businessType == null;

  bool get hasDates => from != null || to != null;

  /// Number of filters on, for the collapsed filter panel.
  int get activeCount =>
      (hasDates ? 1 : 0) +
      (discountType != null ? 1 : 0) +
      (businessType != null ? 1 : 0);

  HistoryFilter withDates(DateTime? from, DateTime? to) => HistoryFilter(
    from: from,
    to: to,
    discountType: discountType,
    businessType: businessType,
  );

  HistoryFilter withDiscountType(DiscountType? type) => HistoryFilter(
    from: from,
    to: to,
    discountType: type,
    businessType: businessType,
  );

  HistoryFilter withBusinessType(BusinessType? type) => HistoryFilter(
    from: from,
    to: to,
    discountType: discountType,
    businessType: type,
  );

  /// Query parameters for `GET /beneficiary/transactions`.
  Map<String, dynamic> toQuery() => {
    if (from != null) 'from': ManilaTime.queryDate(from!),
    if (to != null) 'to': ManilaTime.queryDate(to!),
    if (discountType != null) 'discountType': discountType!.toJson(),
    if (businessType != null) 'businessType': businessType!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is HistoryFilter &&
      other.from == from &&
      other.to == to &&
      other.discountType == discountType &&
      other.businessType == businessType;

  @override
  int get hashCode => Object.hash(from, to, discountType, businessType);
}

/// History filters the phone applies to the loaded list, because the API has
/// no search: text over the store name, branch and reference number, and one
/// store.
class HistorySearch {
  const HistorySearch({this.query = '', this.storeKey});

  final String query;

  /// [TransactionEstablishment.key] of the chosen store.
  final String? storeKey;

  bool get hasQuery => query.trim().isNotEmpty;

  bool get isActive => hasQuery || storeKey != null;

  int get activeCount => (hasQuery ? 1 : 0) + (storeKey != null ? 1 : 0);

  bool matches(BeneficiaryTransaction tx) {
    final store = tx.establishment;
    if (storeKey != null && store?.key != storeKey) return false;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return tx.reference.toLowerCase().contains(q) ||
        (store != null &&
            (store.name.toLowerCase().contains(q) ||
                store.branch.toLowerCase().contains(q)));
  }

  List<BeneficiaryTransaction> apply(List<BeneficiaryTransaction> items) =>
      isActive ? items.where(matches).toList(growable: false) : items;

  @override
  bool operator ==(Object other) =>
      other is HistorySearch &&
      other.query == query &&
      other.storeKey == storeKey;

  @override
  int get hashCode => Object.hash(query, storeKey);
}

class TransactionsRepository {
  TransactionsRepository(this._api, LocalStorageService storage)
    : _cache = JsonCache(storage);

  final ApiClient _api;
  final JsonCache _cache;

  static const _firstPageKey = 'transactions.page1';
  static const _recentKey = 'transactions.recent';
  static const _savingsKey = 'savings.all';

  /// `GET /beneficiary/transactions?from&to&discountType&businessType&page&limit`.
  /// The unfiltered first page at the normal page size is cached for offline
  /// use.
  Future<PageResult<BeneficiaryTransaction>> fetchPage({
    required int page,
    HistoryFilter filter = const HistoryFilter(),
    int limit = AppConfig.transactionsPageSize,
  }) async {
    final result = await _fetch(page: page, filter: filter, limit: limit);
    if (page == 1 &&
        filter.isEmpty &&
        limit == AppConfig.transactionsPageSize) {
      await _cache.write(_firstPageKey, _pageJson(result));
    }
    return result;
  }

  Cached<PageResult<BeneficiaryTransaction>>? cachedFirstPage() => _cache.read(
    _firstPageKey,
    (json) => PageResult.fromJson(json, BeneficiaryTransaction.fromJson),
  );

  /// The latest transactions for Home, kept for offline viewing.
  Future<Cached<List<BeneficiaryTransaction>>> fetchRecent({
    int count = AppConfig.homeRecentCount,
  }) async {
    final result = await _fetch(
      page: 1,
      filter: const HistoryFilter(),
      limit: count,
    );
    final savedAt = await _cache.write(_recentKey, {
      'items': result.items.map((t) => t.toJson()).toList(),
    });
    return Cached(result.items, savedAt: savedAt);
  }

  Cached<List<BeneficiaryTransaction>>? cachedRecent() => _cache.read(
    _recentKey,
    (json) => (json['items'] as List)
        .whereType<Map<String, dynamic>>()
        .map(BeneficiaryTransaction.fromJson)
        .toList(growable: false),
  );

  /// `GET /beneficiary/savings-summary?from&to`. `from` and `to` are calendar
  /// dates, both inclusive. The all-time summary is cached for offline use.
  Future<Cached<SavingsSummary>> fetchSavingsSummary({
    DateTime? from,
    DateTime? to,
  }) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/beneficiary/savings-summary',
      query: {
        if (from != null) 'from': ManilaTime.queryDate(from),
        if (to != null) 'to': ManilaTime.queryDate(to),
      },
    );
    final summary = parseResponse(() => SavingsSummary.fromJson(data));
    if (from == null && to == null) {
      return Cached(
        summary,
        savedAt: await _cache.write(_savingsKey, summary.toJson()),
      );
    }
    return Cached(summary, savedAt: DateTime.now().toUtc());
  }

  Cached<SavingsSummary>? cachedSavingsSummary() =>
      _cache.read(_savingsKey, SavingsSummary.fromJson);

  Future<PageResult<BeneficiaryTransaction>> _fetch({
    required int page,
    required HistoryFilter filter,
    required int limit,
  }) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/beneficiary/transactions',
      query: {'page': page, 'limit': limit, ...filter.toQuery()},
    );
    return parseResponse(
      () => PageResult.fromJson(data, BeneficiaryTransaction.fromJson),
    );
  }

  static Map<String, dynamic> _pageJson(
    PageResult<BeneficiaryTransaction> result,
  ) => {
    'items': result.items.map((t) => t.toJson()).toList(),
    'page': result.page,
    'limit': result.limit,
    'total': result.total,
  };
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

class HistorySearchNotifier extends Notifier<HistorySearch> {
  @override
  HistorySearch build() {
    ref.watch(authSessionProvider);
    return const HistorySearch();
  }

  void setQuery(String query) =>
      state = HistorySearch(query: query, storeKey: state.storeKey);

  void setStore(String? storeKey) =>
      state = HistorySearch(query: state.query, storeKey: storeKey);

  void clear() => state = const HistorySearch();
}

final historySearchProvider =
    NotifierProvider<HistorySearchNotifier, HistorySearch>(
      HistorySearchNotifier.new,
    );

class HistoryNotifier extends PagedNotifier<BeneficiaryTransaction> {
  TransactionsRepository get _repo => ref.read(transactionsRepositoryProvider);

  HistoryFilter get _filter => ref.read(historyFilterProvider);

  @override
  Future<PagedState<BeneficiaryTransaction>> build() {
    // A new server filter reloads the list from page 1.
    ref.watch(historyFilterProvider);
    return super.build();
  }

  @override
  bool get enabled => ref.watch(authSessionProvider) != null;

  @override
  int get pageSize => AppConfig.transactionsPageSize;

  @override
  Future<PageResult<BeneficiaryTransaction>> fetchPage(int page, int limit) =>
      _repo.fetchPage(page: page, filter: _filter, limit: limit);

  @override
  Cached<PageResult<BeneficiaryTransaction>>? cachedFirstPage() =>
      _filter.isEmpty ? _repo.cachedFirstPage() : null;

  @override
  String keyOf(BeneficiaryTransaction item) => item.id;

  /// Loads the whole history (up to the configured limit) for the search
  /// and store filters, which run on the phone.
  Future<void> loadAllForSearch() => loadAll(
    pageSize: AppConfig.historySearchPageSize,
    maxItems: AppConfig.historySearchMaxItems,
  );
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, PagedState<BeneficiaryTransaction>>(
      HistoryNotifier.new,
    );

/// All-time savings for Home, cached for offline viewing.
class SavingsSummaryNotifier extends CachedValueNotifier<SavingsSummary> {
  TransactionsRepository get _repo => ref.read(transactionsRepositoryProvider);

  @override
  Cached<SavingsSummary>? readCache() => _repo.cachedSavingsSummary();

  @override
  Future<Cached<SavingsSummary>> fetch() => _repo.fetchSavingsSummary();
}

final savingsSummaryProvider =
    AsyncNotifierProvider<SavingsSummaryNotifier, Cached<SavingsSummary>?>(
      SavingsSummaryNotifier.new,
    );

/// Savings for the dates chosen in History. Without dates it is the
/// all-time summary, offline copy included. The API counts dates only, so
/// the screen says which other filters the total leaves out.
final historySummaryProvider = FutureProvider<SavingsSummary?>((ref) async {
  final (from, to) = ref.watch(
    historyFilterProvider.select((f) => (f.from, f.to)),
  );
  if (ref.watch(authSessionProvider) == null) return null;
  if (from == null && to == null) {
    return (await ref.watch(savingsSummaryProvider.future))?.value;
  }
  final fresh = await ref
      .read(transactionsRepositoryProvider)
      .fetchSavingsSummary(from: from, to: to);
  return fresh.value;
});

/// The latest transactions for Home.
class RecentTransactionsNotifier
    extends CachedValueNotifier<List<BeneficiaryTransaction>> {
  TransactionsRepository get _repo => ref.read(transactionsRepositoryProvider);

  @override
  Cached<List<BeneficiaryTransaction>>? readCache() => _repo.cachedRecent();

  @override
  Future<Cached<List<BeneficiaryTransaction>>> fetch() => _repo.fetchRecent();
}

final recentTransactionsProvider =
    AsyncNotifierProvider<
      RecentTransactionsNotifier,
      Cached<List<BeneficiaryTransaction>>?
    >(RecentTransactionsNotifier.new);

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_exception.dart';
import 'cached.dart';
import 'page_result.dart';

/// A list loaded page by page.
class PagedState<T> {
  const PagedState({
    required this.items,
    required this.page,
    required this.total,
    this.loadingMore = false,
    this.loadMoreError,
    this.staleError,
    this.savedAt,
  });

  const PagedState.empty()
    : items = const [],
      page = 0,
      total = 0,
      loadingMore = false,
      loadMoreError = null,
      staleError = null,
      savedAt = null;

  final List<T> items;

  /// Last page loaded (1-based).
  final int page;
  final int total;
  final bool loadingMore;

  /// The last "load more" failed; the items shown are still valid.
  final ApiException? loadMoreError;

  /// Refresh failed; [items] are the cached first page.
  final ApiException? staleError;
  final DateTime? savedAt;

  bool get hasMore => items.length < total && staleError == null;

  PagedState<T> copyWith({
    bool? loadingMore,
    ApiException? loadMoreError,
    bool clearLoadMoreError = false,
    ApiException? staleError,
  }) => PagedState(
    items: items,
    page: page,
    total: total,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreError: clearLoadMoreError
        ? null
        : loadMoreError ?? this.loadMoreError,
    staleError: staleError ?? this.staleError,
    savedAt: savedAt,
  );
}

/// Loads page 1 (cache first when available), then more pages on demand.
/// Subclasses say how to fetch a page and how to read the cached first page.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedState<T>> {
  /// Fetches one page. Throws [ApiException].
  Future<PageResult<T>> fetchPage(int page);

  /// Cached first page for offline viewing, or null.
  Cached<PageResult<T>>? cachedFirstPage() => null;

  /// Stable id used to drop duplicates when records shift between pages.
  String keyOf(T item);

  /// False when the list should be empty (signed out).
  bool get enabled;

  @override
  Future<PagedState<T>> build() async {
    if (!enabled) return const PagedState.empty();
    final cached = cachedFirstPage();
    if (cached != null) {
      unawaited(refresh());
      return _fromPage(cached.value, savedAt: cached.savedAt);
    }
    return _fromPage(await fetchPage(1));
  }

  /// Reloads page 1. Keeps the shown items when the refresh fails.
  Future<void> refresh() async {
    try {
      final first = await fetchPage(1);
      if (ref.mounted) state = AsyncData(_fromPage(first));
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      final current = state.value ?? _fromCache();
      if (current != null && current.items.isNotEmpty) {
        state = AsyncData(current.copyWith(staleError: e));
      } else {
        state = AsyncError(e, StackTrace.current);
      }
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final next = await fetchPage(current.page + 1);
      if (!ref.mounted) return;
      final seen = current.items.map(keyOf).toSet();
      state = AsyncData(
        PagedState(
          items: [
            ...current.items,
            ...next.items.where((i) => !seen.contains(keyOf(i))),
          ],
          page: next.page,
          total: next.total,
          savedAt: current.savedAt,
        ),
      );
    } on ApiException catch (e) {
      if (ref.mounted) {
        state = AsyncData(
          current.copyWith(loadingMore: false, loadMoreError: e),
        );
      }
    }
  }

  PagedState<T>? _fromCache() {
    final cached = cachedFirstPage();
    return cached == null
        ? null
        : _fromPage(cached.value, savedAt: cached.savedAt);
  }

  PagedState<T> _fromPage(PageResult<T> p, {DateTime? savedAt}) => PagedState(
    items: p.items,
    page: p.page,
    total: p.total,
    savedAt: savedAt,
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/paged.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../../establishments/domain/business_type.dart';
import '../data/transactions_repository.dart';
import '../domain/beneficiary_transaction.dart';
import 'widgets/transaction_tile.dart';

/// FR-30: the holder's discount history with its total and filters.
///
/// Dates, discount type and store type are sent to the server. Search and
/// the store filter run on the phone over the loaded history, because the
/// API has neither; the whole history is loaded for them, up to
/// [AppConfig.historySearchMaxItems] purchases.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _scroll = ScrollController();
  late final TextEditingController _searchText;
  Timer? _debounce;
  bool _filtersOpen = false;

  @override
  void initState() {
    super.initState();
    _searchText = TextEditingController(
      text: ref.read(historySearchProvider).query,
    );
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchText.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Search and the store filter load the whole list themselves.
    if (ref.read(historySearchProvider).isActive) return;
    if (_scroll.position.extentAfter < 400) {
      ref.read(historyProvider.notifier).loadMore();
    }
  }

  /// Loads the whole history when search or the store filter is on and part
  /// of it is still on the server. Runs after the current frame so it never
  /// changes a provider while widgets are building.
  void _scheduleLoadAll() => Future.microtask(() {
    if (!mounted) return;
    final search = ref.read(historySearchProvider);
    final history = ref.read(historyProvider);
    // A new server filter is still loading page 1; wait for it.
    if (history.isLoading) return;
    final state = history.value;
    if (!search.isActive || state == null) return;
    if (!state.hasMore || state.loadingMore || state.loadMoreError != null) {
      return;
    }
    if (state.items.length >= AppConfig.historySearchMaxItems) return;
    ref.read(historyProvider.notifier).loadAllForSearch();
  });

  void _onSearchChanged(String text) {
    setState(() {}); // Shows or hides the clear button.
    _debounce?.cancel();
    _debounce = Timer(AppConfig.searchDebounce, () {
      if (mounted) ref.read(historySearchProvider.notifier).setQuery(text);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchText.clear();
    setState(() {});
    ref.read(historySearchProvider.notifier).setQuery('');
  }

  void _clearAll() {
    _debounce?.cancel();
    _searchText.clear();
    setState(() {});
    ref.read(historySearchProvider.notifier).clear();
    ref.read(historyFilterProvider.notifier).clear();
  }

  void _setFilter(HistoryFilter filter) =>
      ref.read(historyFilterProvider.notifier).set(filter);

  Future<void> _refresh() async {
    final filter = ref.read(historyFilterProvider);
    if (filter.hasDates) {
      ref.invalidate(historySummaryProvider);
    } else {
      unawaited(ref.read(savingsSummaryProvider.notifier).refresh());
    }
    await ref.read(historyProvider.notifier).refresh();
  }

  void _retryTotal() {
    if (!ref.read(historyFilterProvider).hasDates) {
      ref.invalidate(savingsSummaryProvider);
    }
    ref.invalidate(historySummaryProvider);
  }

  Future<void> _pickDates() async {
    final l10n = context.l10n;
    final filter = ref.read(historyFilterProvider);
    final today = ManilaTime.day(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(AppConfig.historyFirstYear),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: filter.from != null && filter.to != null
          ? DateTimeRange(start: filter.from!, end: filter.to!)
          : null,
      helpText: l10n.historyDatePickerHelp,
    );
    if (!mounted || picked == null) return;
    _setFilter(
      ref.read(historyFilterProvider).withDates(picked.start, picked.end),
    );
  }

  Future<void> _pickStore() async {
    // The store list comes from the holder's own history, so load all of it.
    final state = ref.read(historyProvider).value;
    if (state != null &&
        state.hasMore &&
        !state.loadingMore &&
        state.items.length < AppConfig.historySearchMaxItems) {
      unawaited(ref.read(historyProvider.notifier).loadAllForSearch());
    }
    final result = await showModalBottomSheet<({String? key})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.card,
      builder: (_) =>
          _StorePickerSheet(selected: ref.read(historySearchProvider).storeKey),
    );
    if (!mounted || result == null) return;
    ref.read(historySearchProvider.notifier).setStore(result.key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final history = ref.watch(historyProvider);
    final filter = ref.watch(historyFilterProvider);
    final search = ref.watch(historySearchProvider);

    ref.listen(historyProvider, (_, _) => _scheduleLoadAll());
    ref.listen(historySearchProvider, (_, _) => _scheduleLoadAll());

    final state = history.value;
    final activeCount = filter.activeCount + search.activeCount;
    // New filters: the old list stays until the new one arrives.
    final reloading = history.isLoading && state != null;

    final top = <Widget>[
      if (state?.staleError != null && state?.savedAt != null) ...[
        StaleBanner(error: state!.staleError!, savedAt: state.savedAt!),
        const SizedBox(height: AppDimens.sectionGap),
      ],
      _TotalCard(filter: filter, search: search, onRetry: _retryTotal),
      const SizedBox(height: AppDimens.sectionGap),
      _FiltersPanel(
        open: _filtersOpen,
        activeCount: activeCount,
        onToggle: () => setState(() => _filtersOpen = !_filtersOpen),
        child: _filterFields(filter, search, activeCount),
      ),
      const SizedBox(height: AppDimens.sectionGap),
    ];

    final List<BeneficiaryTransaction> visible;
    final Widget? status;
    final Widget? footer;
    if (state == null) {
      visible = const [];
      status = null;
      footer = history.hasError
          ? ErrorView(
              error: history.error!,
              onRetry: () => ref.invalidate(historyProvider),
            )
          : LoadingView(label: l10n.historyLoading);
    } else {
      final result = _listParts(state, filter, search, activeCount);
      visible = result.visible;
      status = result.status;
      footer = result.footer;
    }

    return AppScaffold(
      title: l10n.navHistory,
      scrollable: false,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                16,
                AppDimens.pagePadding,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  ...top,
                  if (reloading) ...[
                    Semantics(
                      label: l10n.historyLoading,
                      child: const LinearProgressIndicator(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ?status,
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
              ),
              sliver: SliverList.separated(
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => TransactionCard(
                  tx: visible[i],
                  onTap: () =>
                      context.push('/history/details', extra: visible[i]),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                12,
                AppDimens.pagePadding,
                24,
              ),
              sliver: SliverToBoxAdapter(child: footer),
            ),
          ],
        ),
      ),
    );
  }

  /// The list, the line above it and the area below it, for a loaded
  /// history.
  ({List<BeneficiaryTransaction> visible, Widget? status, Widget? footer})
  _listParts(
    PagedState<BeneficiaryTransaction> state,
    HistoryFilter filter,
    HistorySearch search,
    int activeCount,
  ) {
    final l10n = context.l10n;
    final palette = context.palette;

    // Search waits for the whole history before it shows matches.
    if (search.isActive && state.loadingMore) {
      return (
        visible: const [],
        status: null,
        footer: LoadingView(label: l10n.historyLoadingAll),
      );
    }

    final visible = search.apply(state.items);
    final notAllLoaded = state.hasMore;
    final capped =
        search.isActive &&
        notAllLoaded &&
        state.items.length >= AppConfig.historySearchMaxItems;

    if (visible.isEmpty && !notAllLoaded && state.loadMoreError == null) {
      final noFilters = activeCount == 0;
      return (
        visible: const [],
        status: null,
        footer: noFilters
            ? EmptyView(
                icon: Icons.receipt_long_outlined,
                title: l10n.historyEmptyTitle,
                message: l10n.historyEmptyBody,
              )
            : EmptyView(
                icon: Icons.search_off,
                title: l10n.historyNoMatchTitle,
                message: l10n.historyNoMatchBody,
                action: OutlinedAppButton(
                  label: l10n.historyClearFilters,
                  icon: Icons.filter_alt_off_outlined,
                  onPressed: _clearAll,
                ),
              ),
      );
    }

    Widget? status;
    if (!search.isActive || !notAllLoaded || capped) {
      final count = search.isActive ? visible.length : state.total;
      var text = l10n.historyShowing(count);
      // Purchases whose discount is not confirmed yet add nothing.
      final discounts = visible.map((t) => t.discountCentavos).nonNulls;
      if (!notAllLoaded && discounts.isNotEmpty) {
        final saved = discounts.reduce((a, b) => a + b);
        text = '$text · ${l10n.historySavedTotal(Money.format(saved))}';
      }
      status = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                text,
                style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
              ),
            ),
            if (capped) ...[
              const SizedBox(height: 4),
              Text(
                l10n.historySearchCapped(state.items.length),
                style: AppTextStyles.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final notifier = ref.read(historyProvider.notifier);
    Widget? footer;
    if (state.loadMoreError != null) {
      footer = SectionError(
        message: l10n.apiError(state.loadMoreError!),
        onRetry: search.isActive
            ? notifier.loadAllForSearch
            : notifier.loadMore,
      );
    } else if (state.loadingMore) {
      footer = LoadingView(label: l10n.loadingMore);
    } else if (notAllLoaded && !search.isActive) {
      footer = OutlinedAppButton(
        label: l10n.loadMore,
        icon: Icons.expand_more,
        onPressed: notifier.loadMore,
      );
    }
    return (visible: visible, status: status, footer: footer);
  }

  Widget _filterFields(
    HistoryFilter filter,
    HistorySearch search,
    int activeCount,
  ) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: l10n.historySearchLabel,
          child: TextField(
            controller: _searchText,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.historySearchHint,
              prefixIcon: Icon(Icons.search, color: palette.textSecondary),
              suffixIcon: _searchText.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clearSearch,
                      onPressed: _clearSearch,
                      icon: Icon(Icons.close, color: palette.textSecondary),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        PickerField(
          label: l10n.historyDateLabel,
          placeholder: l10n.historyAllDates,
          icon: Icons.date_range,
          value: _dateLabel(filter),
          onTap: _pickDates,
          onClear: () => _setFilter(filter.withDates(null, null)),
          clearTooltip: l10n.historyClearDates,
        ),
        const SizedBox(height: 16),
        PickerField(
          label: l10n.historyStoreLabel,
          placeholder: l10n.historyAllStores,
          icon: Icons.storefront_outlined,
          value: search.storeKey == null ? null : storeLabel(search.storeKey!),
          onTap: _pickStore,
          onClear: () =>
              ref.read(historySearchProvider.notifier).setStore(null),
          clearTooltip: l10n.historyClearStore,
        ),
        const SizedBox(height: 16),
        OptionChips<DiscountType>(
          label: l10n.historyDiscountTypeLabel,
          allLabel: l10n.filterAll,
          options: [
            for (final type in DiscountType.values)
              (type, l10n.discountType(type)),
          ],
          selected: filter.discountType,
          onSelected: (type) => _setFilter(filter.withDiscountType(type)),
        ),
        const SizedBox(height: 16),
        OptionChips<BusinessType>(
          label: l10n.historyStoreTypeLabel,
          allLabel: l10n.filterAll,
          options: [
            for (final type in BusinessType.values)
              (type, l10n.businessType(type)),
          ],
          selected: filter.businessType,
          onSelected: (type) => _setFilter(filter.withBusinessType(type)),
        ),
        if (activeCount > 0) ...[
          const SizedBox(height: 20),
          OutlinedAppButton(
            label: l10n.historyClearFilters,
            icon: Icons.filter_alt_off_outlined,
            onPressed: _clearAll,
          ),
        ],
      ],
    );
  }

  static String? _dateLabel(HistoryFilter filter) {
    final from = filter.from;
    final to = filter.to;
    if (from == null && to == null) return null;
    if (from == null || to == null) return ManilaTime.calendarDate(from ?? to!);
    if (DateUtils.isSameDay(from, to)) return ManilaTime.calendarDate(from);
    return '${ManilaTime.calendarDate(from)} – ${ManilaTime.calendarDate(to)}';
  }
}

/// "Name · Branch" for a [TransactionEstablishment.key].
String storeLabel(String key) {
  final parts = key.split('\u0000');
  final name = parts.first;
  final branch = parts.length > 1 ? parts[1] : '';
  return branch.isEmpty ? name : '$name · $branch';
}

/// Which filters the total covers. The savings summary API counts dates
/// only; the discount type is picked from its per-type totals. Store type,
/// search and store are not counted, so the card says so when any is on.
String? historyTotalNote(
  AppLocalizations l10n,
  HistoryFilter filter,
  HistorySearch search,
) {
  final leftOut = filter.businessType != null || search.isActive;
  if (!leftOut) return null;
  final hasType = filter.discountType != null;
  if (filter.hasDates) {
    return hasType
        ? l10n.historyTotalNoteDatesAndType
        : l10n.historyTotalNoteDates;
  }
  return hasType ? l10n.historyTotalNoteType : l10n.historyTotalNoteAll;
}

class _TotalCard extends ConsumerWidget {
  const _TotalCard({
    required this.filter,
    required this.search,
    required this.onRetry,
  });

  final HistoryFilter filter;
  final HistorySearch search;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final summary = ref.watch(historySummaryProvider);

    final Widget content;
    final value = summary.value;
    if (value == null) {
      content = summary.hasError
          ? SectionError(message: l10n.historyTotalError, onRetry: onRetry)
          : Semantics(
              label: l10n.loading,
              excludeSemantics: true,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
    } else {
      final total = value.totalFor(filter.discountType);
      final amount = Money.format(total.discountCentavos);
      final note = historyTotalNote(l10n, filter, search);
      // A purchase without a known type is in none of the per-type lists.
      final leftOut = filter.discountType == null
          ? value.withoutAmountCount
          : 0;
      // Not "No purchases" while the only purchases are under review.
      final count = total.transactionCount == 0 && leftOut > 0
          ? null
          : l10n.historyTotalCount(total.transactionCount);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: ['${l10n.historyTotalTitle}: $amount', ?count].join(', '),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.historyTotalTitle,
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  amount,
                  style: AppTextStyles.amountLarge.copyWith(
                    color: palette.primary,
                  ),
                ),
                if (count != null)
                  Text(
                    count,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          for (final text in [
            if (leftOut > 0) l10n.totalLeftOut(leftOut),
            ?note,
          ]) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.info_outline,
                    size: 20,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }
    return InfoCard(color: palette.tint, child: content);
  }
}

/// The filters in one card that opens and closes. The header says how many
/// filters are on while it is closed.
class _FiltersPanel extends StatelessWidget {
  const _FiltersPanel({
    required this.open,
    required this.activeCount,
    required this.onToggle,
    required this.child,
  });

  final bool open;
  final int activeCount;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final toggleText = open ? l10n.historyFiltersHide : l10n.historyFiltersShow;
    final onCount = l10n.historyFiltersOn(activeCount);

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.historyFiltersTitle,
          style: AppTextStyles.subtitle.copyWith(color: palette.text),
        ),
        Text(
          onCount,
          style: AppTextStyles.label.copyWith(
            color: activeCount > 0 ? palette.primary : palette.textSecondary,
          ),
        ),
      ],
    );
    final toggle = Text.rich(
      TextSpan(
        text: toggleText,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(
              open ? Icons.expand_less : Icons.expand_more,
              color: palette.primary,
            ),
          ),
        ],
      ),
      style: AppTextStyles.bodyStrong.copyWith(color: palette.primary),
    );
    final icon = Icon(Icons.tune, color: palette.primary);
    final stacked = useStackedRows(context);

    final header = Semantics(
      button: true,
      label: '${l10n.historyFiltersTitle}, $onCount. $toggleText',
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.cardPadding,
              vertical: 12,
            ),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          icon,
                          const SizedBox(width: 12),
                          Expanded(child: titleBlock),
                        ],
                      ),
                      const SizedBox(height: 6),
                      toggle,
                    ],
                  )
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: 12),
                      Expanded(child: titleBlock),
                      const SizedBox(width: 8),
                      toggle,
                    ],
                  ),
          ),
        ),
      ),
    );

    return InfoCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.cardPadding,
                0,
                AppDimens.cardPadding,
                AppDimens.cardPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [const CardDivider(space: 20), child],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom sheet listing the stores in the holder's own history. Returns the
/// chosen store key, or a null key for "All stores".
class _StorePickerSheet extends ConsumerWidget {
  const _StorePickerSheet({required this.selected});

  final String? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final state = ref.watch(historyProvider).value;
    final loading = state == null || state.loadingMore;

    final stores =
        <String, TransactionEstablishment>{
          for (final tx in state?.items ?? const <BeneficiaryTransaction>[])
            if (tx.establishment != null)
              tx.establishment!.key: tx.establishment!,
        }.values.toList()..sort((a, b) {
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName != 0
              ? byName
              : a.branch.toLowerCase().compareTo(b.branch.toLowerCase());
        });

    final Widget body;
    if (loading) {
      body = LoadingView(label: l10n.historyStoresLoading);
    } else {
      body = ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding,
          0,
          AppDimens.pagePadding,
          24,
        ),
        children: [
          _StoreOption(
            title: l10n.historyAllStores,
            selected: selected == null,
            onTap: () => Navigator.of(context).pop((key: null)),
          ),
          for (final store in stores)
            _StoreOption(
              title: store.name,
              subtitle: [
                if (store.branch.isNotEmpty) store.branch,
                l10n.businessType(store.businessType),
              ].join(' · '),
              selected: selected == store.key,
              onTap: () => Navigator.of(context).pop((key: store.key)),
            ),
          if (stores.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                l10n.historyNoStores,
                style: AppTextStyles.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
          if (state.loadMoreError != null) ...[
            const SizedBox(height: 8),
            SectionError(
              message: l10n.apiError(state.loadMoreError!),
              onRetry: ref.read(historyProvider.notifier).loadAllForSearch,
            ),
          ],
        ],
      );
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                0,
                AppDimens.pagePadding,
                12,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.historyStorePickerTitle,
                  style: AppTextStyles.title.copyWith(color: palette.primary),
                ),
              ),
            ),
            Flexible(child: body),
          ],
        ),
      ),
    );
  }
}

class _StoreOption extends StatelessWidget {
  const _StoreOption({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: subtitle == null ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: palette.text,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppTextStyles.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 24,
                  child: selected
                      ? Icon(Icons.check, color: palette.primary)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/paged.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../data/transactions_repository.dart';
import '../domain/beneficiary_transaction.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(historyProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final filter = ref.read(historyFilterProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange: filter.isEmpty
          ? null
          : DateTimeRange(start: filter.from ?? today, end: filter.to ?? today),
      helpText: 'Show purchases from',
    );
    if (picked != null) {
      ref
          .read(historyFilterProvider.notifier)
          .set(HistoryFilter(from: picked.start, to: picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final filter = ref.watch(historyFilterProvider);
    final state = history.value;

    final Widget content;
    if (state == null) {
      content = history.hasError
          ? ErrorView(
              error: history.error!,
              onRetry: () => ref.invalidate(historyProvider),
            )
          : const LoadingView(label: 'Loading your history');
    } else {
      content = RefreshIndicator(
        onRefresh: () => ref.read(historyProvider.notifier).refresh(),
        child: _HistoryList(
          state: state,
          controller: _scroll,
          filtered: !filter.isEmpty,
          onRetryMore: () => ref.read(historyProvider.notifier).loadMore(),
        ),
      );
    }

    return AppScaffold(
      title: 'History',
      scrollable: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              4,
              AppDimens.pagePadding,
              8,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.date_range, size: 18),
                  label: Text(
                    filter.isEmpty
                        ? 'All dates'
                        : '${ManilaTime.calendarDate(filter.from!)} – '
                              '${ManilaTime.calendarDate(filter.to!)}',
                  ),
                  onPressed: _pickRange,
                ),
                if (!filter.isEmpty)
                  TextButton(
                    onPressed: () =>
                        ref.read(historyFilterProvider.notifier).clear(),
                    child: const Text('Show all'),
                  ),
              ],
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.state,
    required this.controller,
    required this.filtered,
    required this.onRetryMore,
  });

  final PagedState<BeneficiaryTransaction> state;
  final ScrollController controller;
  final bool filtered;
  final VoidCallback onRetryMore;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    if (state.staleError != null && state.savedAt != null) {
      rows
        ..add(StaleBanner(error: state.staleError!, savedAt: state.savedAt!))
        ..add(const SizedBox(height: 12));
    }
    if (state.items.isEmpty) {
      rows.add(
        EmptyView(
          icon: Icons.receipt_long_outlined,
          title: filtered ? 'No purchases in these dates' : 'No purchases yet',
          message: filtered
              ? 'Try other dates.'
              : 'Discounts recorded when you show your card at a '
                    'participating store will appear here.',
        ),
      );
    }

    DateTime? currentDay;
    for (final tx in state.items) {
      final day = ManilaTime.day(tx.createdAt);
      if (day != currentDay) {
        currentDay = day;
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                ManilaTime.dayLabel(tx.createdAt).toUpperCase(),
                style: AppTextStyles.label,
              ),
            ),
          ),
        );
      }
      rows.add(_TransactionTile(tx: tx));
    }

    if (state.loadingMore) {
      rows.add(const LoadingView(label: 'Loading more'));
    } else if (state.loadMoreError != null) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                state.loadMoreError!.userMessage,
                style: AppTextStyles.muted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              OutlinedAppButton(
                label: 'Load more',
                icon: Icons.refresh,
                onPressed: onRetryMore,
              ),
            ],
          ),
        ),
      );
    } else if (state.items.isNotEmpty && !state.hasMore) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            '${state.total} ${state.total == 1 ? 'purchase' : 'purchases'}',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted,
          ),
        ),
      );
    }

    return ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        0,
        AppDimens.pagePadding,
        24,
      ),
      children: rows,
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});

  final BeneficiaryTransaction tx;

  @override
  Widget build(BuildContext context) {
    final store = tx.establishment;
    final storeName = store == null ? 'Store' : store.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          onTap: () => context.push('/history/details', extra: tx),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(storeName, style: AppTextStyles.bodyStrong),
                      if (store != null && store.branch.isNotEmpty)
                        Text(store.branch, style: AppTextStyles.muted),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            ManilaTime.time(tx.createdAt),
                            style: AppTextStyles.muted,
                          ),
                          if (tx.receiptStatus == ReceiptStatus.needsReview)
                            const AppBadge(
                              label: 'Under review',
                              background: AppColors.warningBackground,
                              foreground: AppColors.warningForeground,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '−${Money.format(tx.discountCentavos)}',
                      style: AppTextStyles.subtitle.copyWith(
                        color: AppColors.successForeground,
                      ),
                    ),
                    Text(
                      'of ${Money.format(tx.totalCentavos)}',
                      style: AppTextStyles.muted,
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: AppColors.inactiveIcon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

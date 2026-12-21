import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../verify/domain/cardholder.dart';
import '../data/transaction_repository.dart';
import '../domain/discount_transaction.dart';

enum DateFilter {
  all('All dates'),
  today('Today'),
  thisWeek('This week'),
  last7('Last 7 days'),
  last30('Last 30 days');

  const DateFilter(this.label);
  final String label;

  bool matches(DateTime dt, DateTime now) {
    final today = AppDates.startOfDay(now);
    return switch (this) {
      DateFilter.all => true,
      DateFilter.today => AppDates.isSameDay(dt, now),
      DateFilter.thisWeek => !dt.isBefore(AppDates.startOfWeek(now)),
      DateFilter.last7 => !dt.isBefore(
        DateTime(today.year, today.month, today.day - 6),
      ),
      DateFilter.last30 => !dt.isBefore(
        DateTime(today.year, today.month, today.day - 29),
      ),
    };
  }
}

enum CardFilter {
  all('All cards'),
  sc('SC'),
  pwd('PWD');

  const CardFilter(this.label);
  final String label;

  bool matches(CardType t) => switch (this) {
    CardFilter.all => true,
    CardFilter.sc => t == CardType.sc,
    CardFilter.pwd => t == CardType.pwd,
  };
}

enum StatusFilter {
  all('All statuses'),
  ok('OK'),
  needsReview('Needs review');

  const StatusFilter(this.label);
  final String label;

  bool matches(ReceiptStatus s) => switch (this) {
    StatusFilter.all => true,
    StatusFilter.ok => s == ReceiptStatus.ok,
    StatusFilter.needsReview => s == ReceiptStatus.needsReview,
  };
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _search = TextEditingController();
  DateFilter _date = DateFilter.all;
  CardFilter _card = CardFilter.all;
  StatusFilter _status = StatusFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DiscountTransaction> _apply(List<DiscountTransaction> items) {
    final now = DateTime.now();
    final q = _search.text.trim().toLowerCase();
    return items.where((t) {
      if (!_date.matches(t.createdAt, now)) return false;
      if (!_card.matches(t.cardType)) return false;
      if (!_status.matches(t.receiptStatus)) return false;
      if (q.isEmpty) return true;
      if (t.reference.toLowerCase().contains(q)) return true;
      return AppConfig.showCardholderName &&
          (t.cardholderName?.toLowerCase().contains(q) ?? false);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<T?> _pick<T>(
    String title,
    List<T> values,
    T current,
    String Function(T) label,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(title, style: AppTextStyles.subtitle),
            ),
            for (final v in values)
              ListTile(
                minTileHeight: 52,
                title: Text(label(v), style: AppTextStyles.body),
                trailing: v == current
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                selected: v == current,
                onTap: () => Navigator.of(context).pop(v),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(transactionsProvider);
    final searchHint = AppConfig.showCardholderName
        ? 'Name or reference'
        : 'Reference';

    return AppScaffold(
      title: 'Transactions',
      scrollable: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FilterChip(
                  label: _date.label,
                  active: _date != DateFilter.all,
                  onTap: () async {
                    final v = await _pick(
                      'Date',
                      DateFilter.values,
                      _date,
                      (d) => d.label,
                    );
                    if (v != null) setState(() => _date = v);
                  },
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: _card.label,
                  active: _card != CardFilter.all,
                  onTap: () async {
                    final v = await _pick(
                      'Card type',
                      CardFilter.values,
                      _card,
                      (c) => c.label,
                    );
                    if (v != null) setState(() => _card = v);
                  },
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: _status.label,
                  active: _status != StatusFilter.all,
                  onTap: () async {
                    final v = await _pick(
                      'Receipt status',
                      StatusFilter.values,
                      _status,
                      (s) => s.label,
                    );
                    if (v != null) setState(() => _status = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: page.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const StatusBanner(
                      tone: BannerTone.error,
                      title: 'Could not load transactions.',
                    ),
                    const SizedBox(height: 12),
                    OutlinedAppButton(
                      label: 'Try again',
                      icon: Icons.refresh,
                      onPressed: () => ref.invalidate(transactionsProvider),
                    ),
                  ],
                ),
              ),
              data: (data) => _HistoryList(
                page: data,
                items: _apply(data.items),
                onRefresh: () =>
                    ref.read(transactionsProvider.notifier).refresh(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Filter: $label',
      excludeSemantics: true,
      child: Material(
        color: active ? AppColors.surfaceTint : AppColors.background,
        shape: StadiumBorder(
          side: BorderSide(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: active ? AppColors.primary : AppColors.text,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.expand_more,
                    size: 20,
                    color: active ? AppColors.primary : AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.page,
    required this.items,
    required this.onRefresh,
  });

  final TransactionPage page;
  final List<DiscountTransaction> items;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    // Group by local day, newest first.
    final groups = <DateTime, List<DiscountTransaction>>{};
    for (final t in items) {
      groups.putIfAbsent(AppDates.startOfDay(t.createdAt), () => []).add(t);
    }

    final children = <Widget>[
      if (page.fromCache)
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: StatusBanner(
            tone: BannerTone.warning,
            title: 'Showing saved data',
            message: 'ALALAY could not be reached. Pull down to try again.',
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Text(
          '${items.length} ${items.length == 1 ? 'transaction' : 'transactions'}',
          style: AppTextStyles.muted,
        ),
      ),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No transactions match.',
            textAlign: TextAlign.center,
            style: AppTextStyles.muted,
          ),
        ),
      for (final entry in groups.entries) ...[
        Container(
          color: AppColors.surfaceTint,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Semantics(
            header: true,
            child: Text(
              '${AppDates.dayLabel(entry.key)} · '
              '${Money.format(entry.value.fold<int>(0, (s, t) => s + t.discountCentavos))} discounts',
              style: AppTextStyles.bodyStrong.copyWith(
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        for (final t in entry.value) _TransactionRow(tx: t),
      ],
      const SizedBox(height: 24),
    ];

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx});
  final DiscountTransaction tx;

  @override
  Widget build(BuildContext context) {
    final title = AppConfig.showCardholderName && tx.cardholderName != null
        ? tx.cardholderName!
        : tx.cardholderId;
    return InkWell(
      onTap: () =>
          context.push('/transactions/${Uri.encodeComponent(tx.reference)}'),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.bodyStrong),
                  const SizedBox(height: 2),
                  Text(
                    '${AppDates.time(tx.createdAt)} · ${tx.reference}',
                    style: AppTextStyles.muted,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      CardTypeBadge(cardType: tx.cardType),
                      if (tx.receiptStatus == ReceiptStatus.needsReview)
                        AppBadge.needsReview(),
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
                  Money.format(tx.totalCentavos),
                  style: AppTextStyles.bodyStrong,
                ),
                const SizedBox(height: 2),
                Text(
                  '− ${Money.format(tx.discountCentavos)}',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.successForeground,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

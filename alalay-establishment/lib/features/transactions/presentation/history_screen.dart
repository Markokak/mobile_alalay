import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../../verify/domain/cardholder.dart';
import '../data/transaction_repository.dart';
import '../domain/discount_transaction.dart';
import '../domain/transaction_filters.dart';
import 'widgets/transaction_tiles.dart';

enum HistoryTab { receipts, discounts }

/// Transactions (designs 14 and 15): the Receipts tab lists records with a
/// receipt photo; the Discount History tab lists every discount by Manila
/// day with date, card type and status filters.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  HistoryTab _tab = HistoryTab.receipts;
  final _receiptSearch = TextEditingController();
  final _discountSearch = TextEditingController();
  TransactionFilter _receiptFilter = const TransactionFilter();
  TransactionFilter _discountFilter = const TransactionFilter();

  @override
  void dispose() {
    _receiptSearch.dispose();
    _discountSearch.dispose();
    super.dispose();
  }

  bool get _receipts => _tab == HistoryTab.receipts;
  TransactionFilter get _filter => _receipts ? _receiptFilter : _discountFilter;

  void _setFilter(TransactionFilter f) => setState(() {
    if (_receipts) {
      _receiptFilter = f;
    } else {
      _discountFilter = f;
    }
  });

  void _clearFilters() => setState(() {
    if (_receipts) {
      _receiptSearch.clear();
      _receiptFilter = const TransactionFilter();
    } else {
      _discountSearch.clear();
      _discountFilter = const TransactionFilter();
    }
  });

  /// A bottom sheet with one choice per row; returns the chosen index.
  Future<int?> _pickIndex(String title, List<String> labels, int selected) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final palette = context.palette;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTextStyles.title.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < labels.length; i++)
                  Semantics(
                    selected: i == selected,
                    inMutuallyExclusiveGroup: true,
                    button: true,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(i),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                i == selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                color: i == selected
                                    ? palette.primary
                                    : palette.textSecondary,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  labels[i],
                                  style: AppTextStyles.body.copyWith(
                                    color: palette.text,
                                    fontWeight: i == selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDates() async {
    final l10n = context.l10n;
    final current = _filter;
    const presets = DatePreset.values;
    final index = await _pickIndex(l10n.filterDatesTitle, [
      for (final p in presets) _presetLabel(l10n, p),
    ], presets.indexOf(current.dates.preset));
    if (index == null || !mounted) return;
    final preset = presets[index];
    if (preset != DatePreset.custom) {
      _setFilter(current.copyWith(dates: DateFilter(preset)));
      return;
    }
    final today = ManilaTime.day(ref.read(clockProvider)());
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(
        today.year,
        today.month,
        today.day - AppConfig.historyWindowDays,
      ),
      lastDate: local(today),
      initialDateRange: current.dates.preset == DatePreset.custom
          ? DateTimeRange(
              start: local(current.dates.from!),
              end: local(current.dates.to!),
            )
          : null,
    );
    if (range == null || !mounted) return;
    DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    _setFilter(
      current.copyWith(
        dates: DateFilter.custom(day(range.start), day(range.end)),
      ),
    );
  }

  Future<void> _pickCardType() async {
    final l10n = context.l10n;
    final options = <CardType?>[null, CardType.sc, CardType.pwd];
    final index = await _pickIndex(l10n.historyCardType, [
      l10n.filterAll,
      l10n.cardTypeSc,
      l10n.cardTypePwdLong,
    ], options.indexOf(_discountFilter.cardType));
    if (index == null) return;
    final type = options[index];
    _setFilter(
      _discountFilter.copyWith(cardType: type, clearCardType: type == null),
    );
  }

  Future<void> _pickStatus() async {
    final l10n = context.l10n;
    final options = <ReceiptStatus?>[
      null,
      ReceiptStatus.ok,
      ReceiptStatus.needsReview,
    ];
    final index = await _pickIndex(l10n.historyStatus, [
      l10n.filterAll,
      l10n.receiptRecorded,
      l10n.receiptNeedsReview,
    ], options.indexOf(_discountFilter.status));
    if (index == null) return;
    final status = options[index];
    _setFilter(
      _discountFilter.copyWith(status: status, clearStatus: status == null),
    );
  }

  static String _presetLabel(AppLocalizations l10n, DatePreset p) =>
      switch (p) {
        DatePreset.all => l10n.filterAll,
        DatePreset.today => l10n.filterToday,
        DatePreset.last7 => l10n.filterLast7,
        DatePreset.last30 => l10n.filterLast30,
        DatePreset.custom => l10n.filterCustom,
      };

  String? _datesValue(AppLocalizations l10n, DateFilter dates) =>
      switch (dates.preset) {
        DatePreset.all => null,
        DatePreset.custom =>
          dates.from == dates.to
              ? ManilaTime.calendarDate(dates.from!)
              : '${ManilaTime.calendarDate(dates.from!)} – '
                    '${ManilaTime.calendarDate(dates.to!)}',
        final p => _presetLabel(l10n, p),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(transactionsProvider);
    final page = async.value;

    final Widget content;
    if (page == null && async.hasError) {
      content = ErrorView(
        error: async.error!,
        onRetry: () => ref.invalidate(transactionsProvider),
      );
    } else if (page == null) {
      content = const LoadingView();
    } else {
      content = RefreshIndicator(
        onRefresh: () => ref.read(transactionsProvider.notifier).refresh(),
        child: _buildList(context, page),
      );
    }

    return AppScaffold(
      scrollable: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              16,
              AppDimens.pagePadding,
              4,
            ),
            child: ChoiceSegments<HistoryTab>(
              options: [
                ChoiceOption(HistoryTab.receipts, l10n.historyTabReceipts),
                ChoiceOption(HistoryTab.discounts, l10n.historyTabDiscounts),
              ],
              selected: _tab,
              onChanged: (t) => setState(() => _tab = t),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, TransactionPage page) {
    final l10n = context.l10n;
    final palette = context.palette;
    final now = ref.watch(clockProvider)();
    final filter = _filter;
    final items = _receipts
        ? filter.receipts(page.items, now)
        : filter.discounts(page.items, now);
    final anyAtAll = _receipts
        ? page.items.any((t) => t.hasReceiptImage)
        : page.items.isNotEmpty;
    final stacked = useStackedRows(context);
    final today = ManilaTime.day(now);
    final yesterday = DateTime.utc(today.year, today.month, today.day - 1);

    String dayLabel(DateTime day) {
      if (day == today) return l10n.filterToday;
      if (day == yesterday) return l10n.historyYesterday;
      return ManilaTime.calendarDate(day);
    }

    void openDetails(DiscountTransaction t) =>
        unawaited(context.push(TransactionRoutes.details(t.reference)));
    void openReceipt(DiscountTransaction t) =>
        unawaited(context.push(TransactionRoutes.receipt(t.reference)));

    final datesPicker = PickerField(
      label: l10n.historyDateRange,
      placeholder: l10n.filterAll,
      value: _datesValue(l10n, filter.dates),
      icon: Icons.calendar_month_outlined,
      onTap: _pickDates,
      onClear: () => _setFilter(filter.copyWith(dates: const DateFilter())),
      clearTooltip: l10n.filterClear,
    );

    final search = TextField(
      controller: _receipts ? _receiptSearch : _discountSearch,
      onChanged: (q) => _setFilter(filter.copyWith(query: q)),
      textInputAction: TextInputAction.search,
      style: AppTextStyles.body.copyWith(color: palette.text),
      decoration: InputDecoration(
        hintText: _receipts
            ? l10n.historySearchReceipts
            : l10n.historySearchDiscounts,
        prefixIcon: Icon(Icons.search, color: palette.textSecondary),
        suffixIcon: filter.query.isEmpty
            ? null
            : IconButton(
                tooltip: l10n.clearSearch,
                icon: const Icon(Icons.close),
                onPressed: () {
                  (_receipts ? _receiptSearch : _discountSearch).clear();
                  _setFilter(filter.copyWith(query: ''));
                },
              ),
      ),
    );

    final filters = <Widget>[
      datesPicker,
      if (!_receipts) ...[
        const SizedBox(height: 12),
        if (stacked) ...[
          _cardTypePicker(l10n),
          const SizedBox(height: 12),
          _statusPicker(l10n),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _cardTypePicker(l10n)),
              const SizedBox(width: 12),
              Expanded(child: _statusPicker(l10n)),
            ],
          ),
      ],
    ];

    final List<Widget> results;
    if (items.isEmpty) {
      final noMatch = anyAtAll && filter.isActive;
      results = [
        ListNotice(
          text: noMatch
              ? (_receipts ? l10n.receiptsNoMatch : l10n.historyNoMatch)
              : (_receipts ? l10n.receiptsEmpty : l10n.historyEmpty),
          icon: noMatch ? Icons.filter_alt_off_outlined : null,
        ),
        if (noMatch) ...[
          const SizedBox(height: 12),
          OutlinedAppButton(
            label: l10n.filterClear,
            icon: Icons.filter_alt_off_outlined,
            onPressed: _clearFilters,
          ),
        ],
      ];
    } else if (_receipts) {
      results = [
        GroupCard(
          children: [
            for (final t in items)
              ReceiptTile(tx: t, onTap: () => openReceipt(t)),
          ],
        ),
      ];
    } else {
      Widget dayCard(DateTime day, List<DiscountTransaction> dayItems) {
        final total = DiscountTotal(dayItems);
        final leftOut = total.withoutAmount;
        // No "₱0.00" for a day whose receipts all wait for review.
        final hasTotal = leftOut < dayItems.length;
        return GroupCard(
          title: dayLabel(day),
          trailing: hasTotal
              ? l10n.historyDayTotal(Money.format(total.centavos))
              : null,
          note: hasTotal && leftOut > 0 ? l10n.totalLeftOut(leftOut) : null,
          children: [
            for (final t in dayItems)
              TransactionTile(tx: t, onTap: () => openDetails(t)),
          ],
        );
      }

      results = [
        for (final (day, dayItems) in groupByManilaDay(items)) ...[
          dayCard(day, dayItems),
          const SizedBox(height: 16),
        ],
      ];
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        12,
        AppDimens.pagePadding,
        24,
      ),
      children: [
        search,
        const SizedBox(height: 12),
        ...filters,
        const SizedBox(height: 16),
        if (page.error case final error?) ...[
          StaleBanner(error: error, savedAt: page.savedAt),
          const SizedBox(height: 12),
        ],
        Semantics(
          liveRegion: true,
          child: Text(
            _receipts
                ? l10n.receiptCount(items.length)
                : l10n.transactionCount(items.length),
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
        ),
        Text(
          l10n.historyWindowNote(AppConfig.historyWindowDays),
          style: AppTextStyles.caption.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        ...results,
      ],
    );
  }

  Widget _cardTypePicker(AppLocalizations l10n) {
    final type = _discountFilter.cardType;
    return PickerField(
      label: l10n.historyCardType,
      placeholder: l10n.filterAll,
      value: type == null ? null : l10n.cardTypeLong(type),
      icon: Icons.badge_outlined,
      onTap: _pickCardType,
    );
  }

  Widget _statusPicker(AppLocalizations l10n) {
    final status = _discountFilter.status;
    return PickerField(
      label: l10n.historyStatus,
      placeholder: l10n.filterAll,
      value: status == null ? null : l10n.receiptStatus(status),
      icon: Icons.fact_check_outlined,
      onTap: _pickStatus,
    );
  }
}

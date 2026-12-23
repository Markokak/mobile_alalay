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
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/auth_session.dart';
import '../../cashier/data/current_cashier.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../transactions/presentation/widgets/transaction_tiles.dart';
import 'widgets/discount_trend_chart.dart';

/// Home (design 02): the cashier on duty and the store, today's count and
/// today's total discount, a large Verify card button, today's transactions
/// and the 7-day chart. "Today" is the Manila day, whatever the phone's time
/// zone. The total has no "20%" beside it: it can include 5% discounts. It
/// leaves out receipts whose discount is not known yet, and says how many.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);
    final async = ref.watch(transactionsProvider);
    final now = ref.watch(clockProvider)();
    final page = async.value;
    final loading = page == null && async.isLoading;
    final failed = page == null && async.hasError;

    final today = [
      for (final t in page?.items ?? const <DiscountTransaction>[])
        if (ManilaTime.isSameDay(t.createdAt, now)) t,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final todayTotal = DiscountTotal(today);

    Future<void> refresh() => ref.read(transactionsProvider.notifier).refresh();

    final Widget todayList;
    if (loading) {
      todayList = const LoadingView();
    } else if (failed) {
      todayList = SectionError(
        message: l10n.homeTodayError,
        onRetry: () => ref.invalidate(transactionsProvider),
      );
    } else if (today.isEmpty) {
      todayList = ListNotice(text: l10n.homeTodayEmpty);
    } else {
      todayList = GroupCard(
        children: [
          for (final t in today)
            TransactionTile(
              tx: t,
              onTap: () => unawaited(
                context.push(
                  TransactionRoutes.details(t.reference, fromHome: true),
                ),
              ),
            ),
        ],
      );
    }

    return AppScaffold(
      scrollable: false,
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            20,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            _DutyCard(
              cashierName: cashier,
              establishment: session?.establishment,
            ),
            const SizedBox(height: 20),
            if (page?.error case final error?) ...[
              StaleBanner(error: error, savedAt: page?.savedAt),
              const SizedBox(height: 16),
            ],
            _StatCard(
              label: l10n.homeTodayCount,
              value: loading || failed ? '—' : '${today.length}',
              caption: ManilaTime.date(now),
            ),
            const SizedBox(height: 16),
            _StatCard(
              label: l10n.homeTodayDiscount,
              value: loading || failed
                  ? '—'
                  : Money.format(todayTotal.centavos),
              caption: l10n.homeToday,
              note: todayTotal.withoutAmount == 0
                  ? null
                  : l10n.totalLeftOut(todayTotal.withoutAmount),
              emphasize: true,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: l10n.homeVerifyCard,
              icon: Icons.qr_code_scanner,
              onPressed: () => context.go(VerifyRoutes.root),
            ),
            const SizedBox(height: 28),
            SectionTitle(l10n.homeTodayCount),
            const SizedBox(height: 12),
            todayList,
            if (AppConfig.showHomeChart && page != null) ...[
              const SizedBox(height: 28),
              InfoCard(
                heading: l10n.homeChartTitle(AppConfig.homeChartDays),
                child: Builder(
                  builder: (context) {
                    final series = DailyDiscountSeries.lastDays(
                      page.items,
                      now: now,
                      days: AppConfig.homeChartDays,
                    );
                    if (series.isEmpty) {
                      return Text(
                        l10n.homeChartEmpty(AppConfig.homeChartDays),
                        style: AppTextStyles.body.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      );
                    }
                    return DiscountTrendChart(series: series);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The cashier and store box at the top of Home. The design's lane and
/// cashier ID are left out: the API has neither.
class _DutyCard extends StatelessWidget {
  const _DutyCard({required this.cashierName, required this.establishment});

  final String? cashierName;
  final Establishment? establishment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final est = establishment;
    final store = est == null
        ? null
        : [
            est.name,
            if (est.branch.isNotEmpty) est.branch,
            if (est.branchCode.isNotEmpty) est.branchCode,
          ].join(' · ');
    final name = cashierName ?? l10n.notSet;

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        decoration: BoxDecoration(
          color: palette.tint,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
        child: Row(
          children: [
            InitialsAvatar(name: name),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.title.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.homeOnDuty,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (store != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      store,
                      style: AppTextStyles.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tinted figure card of the design: an upper-case label, a large value
/// and a caption (today's date, or "Today").
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
    this.note,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final String caption;

  /// Small line under the value (receipts left out of the total).
  final String? note;

  /// The value in the primary color (the discount total).
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      container: true,
      label: ['$label: $value. $caption', ?note].join('. '),
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
        decoration: BoxDecoration(
          color: palette.tint,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverlineLabel(label),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 16,
              runSpacing: 6,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTextStyles.statValue.copyWith(
                      color: emphasize ? palette.primary : palette.text,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    caption,
                    style: AppTextStyles.subtitle.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(
                note!,
                style: AppTextStyles.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../transactions/data/transaction_repository.dart';
import 'widgets/discount_trend_chart.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);
    final transactions = ref.watch(transactionsProvider);
    final establishment = session?.establishment;

    String orNotSet(String? v) => (v == null || v.isEmpty) ? 'Not set' : v;

    return AppScaffold(
      scrollable: false,
      body: RefreshIndicator(
        onRefresh: () => ref.read(transactionsProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            16,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            InfoCard(
              color: AppColors.surfaceTint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    orNotSet(establishment?.name),
                    style: AppTextStyles.title,
                  ),
                  const SizedBox(height: 6),
                  KeyValueRow(
                    label: 'Branch',
                    value: orNotSet(establishment?.branch),
                  ),
                  KeyValueRow(
                    label: 'Business type',
                    value: establishment?.businessType.label ?? 'Not set',
                  ),
                  KeyValueRow(
                    label: 'Cashier on duty',
                    value: cashier?.name ?? '—',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            transactions.when(
              loading: () => const _StatsRow(loading: true),
              error: (e, _) => const StatusBanner(
                tone: BannerTone.error,
                title: 'Could not load transactions.',
              ),
              data: (page) {
                final now = DateTime.now();
                final today = page.items
                    .where((t) => AppDates.isSameDay(t.createdAt, now))
                    .toList();
                final todayDiscount = today.fold<int>(
                  0,
                  (sum, t) => sum + t.discountCentavos,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (page.fromCache) ...[
                      const StatusBanner(
                        tone: BannerTone.warning,
                        title: 'Showing saved data',
                        message: 'ALALAY could not be reached. Pull down to try again.',
                      ),
                      const SizedBox(height: 12),
                    ],
                    _StatsRow(
                      count: today.length,
                      discountCentavos: todayDiscount,
                    ),
                    if (AppConfig.showHomeChart) ...[
                      const SizedBox(height: 16),
                      InfoCard(
                        heading: 'Discounts per day, last 7 days',
                        child: Builder(
                          builder: (context) {
                            final series = DailyDiscountSeries.lastDays(
                              page.items,
                            );
                            if (series.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                ),
                                child: Text(
                                  'No discounts recorded in the last 7 days.',
                                  style: AppTextStyles.muted,
                                ),
                              );
                            }
                            return DiscountTrendChart(series: series);
                          },
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            if (transactions.hasError) ...[
              const SizedBox(height: 12),
              OutlinedAppButton(
                label: 'Try again',
                icon: Icons.refresh,
                onPressed: () => ref.invalidate(transactionsProvider),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    this.count = 0,
    this.discountCentavos = 0,
    this.loading = false,
  });

  final int count;
  final int discountCentavos;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCard(
        label: "TODAY'S TRANSACTIONS",
        value: loading ? '—' : '$count',
        icon: Icons.receipt_long,
      ),
      _StatCard(
        label: 'TOTAL DISCOUNTS TODAY',
        value: loading ? '—' : Money.format(discountCentavos),
        icon: Icons.savings_outlined,
      ),
    ];
    // Stack the cards when large text would squeeze them.
    final scaled = MediaQuery.textScalerOf(context).scale(14) > 20;
    if (scaled) {
      return Column(children: [cards[0], const SizedBox(height: 12), cards[1]]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: cards[0]),
          const SizedBox(width: 12),
          Expanded(child: cards[1]),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(height: 12),
            Text(
              label,
              style: AppTextStyles.label.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTextStyles.statValue.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

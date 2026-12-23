import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/cached.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../../announcements/data/announcements_repository.dart';
import '../../announcements/domain/announcement.dart';
import '../../announcements/presentation/widgets/announcement_tile.dart';
import '../../transactions/data/transactions_repository.dart';
import '../../transactions/domain/beneficiary_transaction.dart';
import '../../transactions/domain/savings_summary.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../data/profile_repository.dart';
import '../domain/cardholder_profile.dart';
import 'widgets/bnpc_week_card.dart';
import 'widgets/card_status_box.dart';

/// Home (FR-28): welcome, card status, total savings, the latest
/// purchases and announcements, participating stores and this week's BNPC
/// balance.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) => Future.wait([
    ref.read(profileProvider.notifier).refresh(),
    ref.read(bnpcUsageProvider.notifier).refresh(),
    ref.read(savingsSummaryProvider.notifier).refresh(),
    ref.read(recentTransactionsProvider.notifier).refresh(),
    ref.read(recentAnnouncementsProvider.notifier).refresh(),
  ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider);
    final cached = profile.value;

    final Widget body;
    if (cached == null) {
      body = profile.hasError
          ? ErrorView(
              error: profile.error!,
              onRetry: () => ref.invalidate(profileProvider),
            )
          : LoadingView(label: l10n.homeLoadingCard);
    } else {
      final p = cached.value;
      final week = ref.watch(bnpcUsageProvider).value?.value ?? p.bnpcWeek;
      body = RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            16,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            if (cached.error != null) ...[
              StaleBanner(error: cached.error!, savedAt: cached.savedAt),
              const SizedBox(height: AppDimens.sectionGap),
            ],
            _Welcome(profile: p),
            const SizedBox(height: AppDimens.sectionGap),
            InfoCard(
              heading: l10n.homeMyCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CardStatusBox(profile: p),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: l10n.homeViewMyCard,
                    icon: Icons.badge_outlined,
                    onPressed: () => context.go('/card'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.sectionGap),
            const _DiscountsCard(),
            const SizedBox(height: AppDimens.sectionGap),
            const _AnnouncementsCard(),
            const SizedBox(height: AppDimens.sectionGap),
            InfoCard(
              heading: l10n.homeStoresTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.homeStoresBody,
                    style: AppTextStyles.body.copyWith(
                      color: context.palette.text,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedAppButton(
                    label: l10n.homeStoresButton,
                    icon: Icons.storefront_outlined,
                    onPressed: () => context.push('/home/stores'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.sectionGap),
            if (week != null)
              BnpcWeekCard(week: week)
            else
              _BnpcPlaceholder(
                error: ref.watch(bnpcUsageProvider).error,
                onRetry: () => ref.invalidate(bnpcUsageProvider),
              ),
          ],
        ),
      );
    }

    return AppScaffold(scrollable: false, body: body);
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.profile});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.homeWelcome,
            style: AppTextStyles.bodyLarge.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            profile.displayName,
            style: AppTextStyles.display.copyWith(color: palette.primary),
          ),
          const SizedBox(height: 10),
          CardTypeBadge(cardType: profile.cardType),
        ],
      ),
    );
  }
}

/// Total savings (all time, from the server) and the latest purchases.
class _DiscountsCard extends ConsumerWidget {
  const _DiscountsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final savings = ref.watch(savingsSummaryProvider);
    final recent = ref.watch(recentTransactionsProvider);

    return InfoCard(
      heading: l10n.homeMyDiscounts,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Total(
            state: savings,
            onRetry: () => ref.invalidate(savingsSummaryProvider),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.homeLatestDiscounts,
            style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
          ),
          const SizedBox(height: 10),
          ..._recentRows(context, ref, recent),
          const SizedBox(height: 14),
          OutlinedAppButton(
            label: l10n.homeSeeAllTransactions,
            icon: Icons.history,
            onPressed: () => context.go('/history'),
          ),
        ],
      ),
    );
  }

  List<Widget> _recentRows(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<Cached<List<BeneficiaryTransaction>>?> recent,
  ) {
    final l10n = context.l10n;
    final items = recent.value?.value;
    if (items == null) {
      if (recent.hasError) {
        return [
          SectionError(
            message: l10n.homeTransactionsError,
            onRetry: () => ref.invalidate(recentTransactionsProvider),
          ),
        ];
      }
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        Text(
          l10n.homeNoDiscounts,
          style: AppTextStyles.body.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
      ];
    }
    return [
      for (final (i, tx) in items.take(AppConfig.homeRecentCount).indexed) ...[
        if (i > 0) const SizedBox(height: 10),
        RecentTransactionTile(
          tx: tx,
          onTap: () => context.push('/home/transaction', extra: tx),
        ),
      ],
    ];
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.state, required this.onRetry});

  final AsyncValue<Cached<SavingsSummary>?> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final summary = state.value?.value;
    if (summary == null) {
      if (state.hasError) {
        return SectionError(message: l10n.homeSavingsError, onRetry: onRetry);
      }
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final total = Money.format(summary.totalDiscountCentavos);
    final leftOut = summary.withoutAmountCount;
    // Not "No purchases yet" while the only purchases are under review.
    final count = summary.transactionCount == 0 && leftOut > 0
        ? null
        : l10n.homeFromPurchases(summary.transactionCount);
    final note = leftOut == 0 ? null : l10n.totalLeftOut(leftOut);
    return Semantics(
      label: ['${l10n.homeTotalDiscounts}: $total', ?count, ?note].join('. '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.homeTotalDiscounts,
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            total,
            style: AppTextStyles.amountLarge.copyWith(color: palette.primary),
          ),
          if (count != null)
            Text(
              count,
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
            ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(note, style: AppTextStyles.body.copyWith(color: palette.text)),
          ],
        ],
      ),
    );
  }
}

/// The latest announcements for the holder's card type and barangay.
class _AnnouncementsCard extends ConsumerWidget {
  const _AnnouncementsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final recent = ref.watch(recentAnnouncementsProvider);
    final items = recent.value?.value;

    final List<Widget> rows;
    if (items == null) {
      rows = recent.hasError
          ? [
              SectionError(
                message: l10n.homeAnnouncementsError,
                onRetry: () => ref.invalidate(recentAnnouncementsProvider),
              ),
            ]
          : const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
            ];
    } else if (items.isEmpty) {
      rows = [
        Text(
          l10n.homeNoAnnouncements,
          style: AppTextStyles.body.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
      ];
    } else {
      rows = [
        for (final (i, Announcement a)
            in items.take(AppConfig.homeRecentCount).indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          AnnouncementTile(
            announcement: a,
            compact: true,
            onTap: () => context.push('/home/announcements/details', extra: a),
          ),
        ],
      ];
    }

    return InfoCard(
      heading: l10n.homeAnnouncements,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...rows,
          const SizedBox(height: 14),
          OutlinedAppButton(
            label: l10n.homeSeeAllAnnouncements,
            icon: Icons.campaign_outlined,
            onPressed: () => context.push('/home/announcements'),
          ),
        ],
      ),
    );
  }
}

class _BnpcPlaceholder extends StatelessWidget {
  const _BnpcPlaceholder({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return InfoCard(
      heading: l10n.bnpcTitle,
      child: error != null
          ? SectionError(message: l10n.bnpcError, onRetry: onRetry)
          : Semantics(
              label: l10n.bnpcLoading,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
    );
  }
}

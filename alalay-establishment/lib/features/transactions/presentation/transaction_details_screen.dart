import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../data/transaction_repository.dart';
import '../domain/discount_transaction.dart';

/// One record: from the loaded list when it is there, otherwise from the
/// API (or the copy saved on this phone when offline). Null when the store
/// has no such record.
final transactionDetailsProvider = FutureProvider.autoDispose
    .family<DiscountTransaction?, String>((ref, reference) async {
      final session = ref.watch(authSessionProvider);
      if (session == null) return null;
      final cached = ref
          .watch(transactionsProvider)
          .value
          ?.items
          .where((t) => t.reference == reference)
          .firstOrNull;
      if (cached != null) return cached;
      return ref
          .read(transactionRepositoryProvider)
          .fetchOne(session.establishment.id, reference);
    });

/// Transaction details (design 17), with item categories, discount type and
/// status added. The card number is masked.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.reference,
    this.fromHome = false,
  });

  final String reference;

  /// Opened from Home, so the receipt photo opens under Home too.
  final bool fromHome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final details = ref.watch(transactionDetailsProvider(reference));

    return AppScaffold(
      title: l10n.detailsTitle,
      onBack: () => context.pop(),
      body: details.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(transactionDetailsProvider(reference)),
        ),
        data: (tx) => tx == null
            ? StatusBanner(
                tone: BannerTone.info,
                icon: Icons.search_off,
                title: l10n.detailsNotFoundTitle,
                message: l10n.detailsNotFoundBody,
              )
            : _Details(tx: tx, fromHome: fromHome),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.tx, required this.fromHome});

  final DiscountTransaction tx;
  final bool fromHome;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = AppConfig.showCardholderName ? tx.cardholderName : null;
    final orNumber = tx.receiptNumber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tx.needsReview) ...[
          StatusBanner(
            tone: BannerTone.warning,
            icon: Icons.flag_outlined,
            title: l10n.receiptNeedsReview,
            message: l10n.savedNeedsReviewBody,
          ),
          const SizedBox(height: 12),
        ],
        for (final flag in tx.flags) ...[
          StatusBanner(
            tone: BannerTone.info,
            title: l10n.flagTitle(flag),
            message: l10n.flagBody(flag),
          ),
          const SizedBox(height: 12),
        ],
        InfoCard(
          heading: tx.reference,
          child: Column(
            children: [
              if (name != null)
                KeyValueRow(label: l10n.resultCardholder, value: name),
              KeyValueRow(
                label: l10n.resultCardType,
                valueWidget: CardTypeBadge(cardType: tx.cardType),
              ),
              KeyValueRow(
                label: l10n.resultCardNumber,
                value: tx.cardholderId,
                semanticValue: l10n.maskedNumberSemantics(
                  IdMasker.visibleTail(tx.cardholderId),
                ),
              ),
              const CardDivider(space: 8),
              KeyValueRow(
                label: l10n.labelPurchase,
                value: Money.format(tx.totalCentavos),
              ),
              KeyValueRow(
                label: l10n.labelDiscount,
                value: '− ${Money.format(tx.discountCentavos)}',
              ),
              KeyValueRow(
                label: l10n.labelDiscountType,
                valueWidget: DiscountTypeBadge(type: tx.discountType),
              ),
              KeyValueRow(
                label: l10n.labelCategories,
                value: l10n.categories(tx.itemCategories),
              ),
              KeyValueRow(
                label: l10n.labelStatus,
                valueWidget: ReceiptStatusBadge(status: tx.receiptStatus),
              ),
              KeyValueRow(
                label: l10n.labelValues,
                value: tx.cashierCorrected
                    ? l10n.valuesCorrected
                    : l10n.valuesAsRead,
              ),
              const CardDivider(space: 8),
              KeyValueRow(
                label: l10n.labelDateTime,
                value: ManilaTime.dateTime(tx.createdAt),
              ),
              KeyValueRow(label: l10n.labelCashier, value: tx.cashierName),
              if (orNumber != null)
                KeyValueRow(label: l10n.labelOrNumber, value: orNumber),
            ],
          ),
        ),
        if (tx.hasReceiptImage) ...[
          const SizedBox(height: 16),
          OutlinedAppButton(
            label: l10n.detailsViewReceipt,
            icon: Icons.receipt_long_outlined,
            onPressed: () => unawaited(
              context.push(
                TransactionRoutes.receipt(tx.reference, fromHome: fromHome),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

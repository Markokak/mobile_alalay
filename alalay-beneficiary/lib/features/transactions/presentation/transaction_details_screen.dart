import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../domain/beneficiary_transaction.dart';
import 'widgets/transaction_tile.dart';

/// Where the details were opened from; picks the back label and the
/// receipt route.
enum DetailsOrigin {
  home('/home/transaction/receipt'),
  history('/history/details/receipt');

  const DetailsOrigin(this.receiptPath);

  final String receiptPath;
}

/// Details of one purchase. The API has no single-transaction endpoint for
/// cardholders, so the screen gets the purchase from the list that opened
/// it. The discount shown is the one the server saved, never a fixed rate.
class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
    required this.origin,
  });

  final BeneficiaryTransaction? transaction;
  final DetailsOrigin origin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final tx = transaction;
    if (tx == null) {
      return AppScaffold(
        title: l10n.navHistory,
        onBack: () => context.pop(),
        body: EmptyView(
          icon: Icons.receipt_long_outlined,
          title: l10n.detailsMissing,
        ),
      );
    }

    final store = tx.establishment;
    final secondary = AppTextStyles.body.copyWith(color: palette.textSecondary);
    final items = tx.itemCategories.isEmpty
        ? l10n.receiptNoItems
        : tx.itemCategories.map(l10n.category).join(', ');

    return AppScaffold(
      title: storeNameOf(context, tx),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (store != null && store.branch.isNotEmpty)
            Text(l10n.detailsBranch(store.branch), style: secondary),
          Text(ManilaTime.dateTime(tx.createdAt), style: secondary),
          const SizedBox(height: AppDimens.sectionGap),
          if (tx.receiptStatus == ReceiptStatus.needsReview) ...[
            StatusBanner(
              tone: BannerTone.warning,
              title: l10n.detailsUnderReviewTitle,
              message: l10n.detailsUnderReviewBody,
            ),
            const SizedBox(height: AppDimens.sectionGap),
          ],
          InfoCard(
            heading: l10n.detailsAmounts,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(
                  label: l10n.detailsPurchaseAmount,
                  value: Money.format(tx.totalCentavos),
                ),
                KeyValueRow(
                  label: l10n.detailsDiscount(
                    l10n.discountType(tx.discountType),
                  ),
                  value: '\u2212${Money.format(tx.discountCentavos)}',
                  valueStyle: AppTextStyles.bodyStrong.copyWith(
                    color: palette.success,
                  ),
                ),
                const CardDivider(space: 12),
                KeyValueRow(
                  label: l10n.detailsAmountPaid,
                  labelStyle: AppTextStyles.bodyStrong.copyWith(
                    color: palette.text,
                  ),
                  value: Money.format(tx.paidCentavos),
                  valueStyle: AppTextStyles.amount.copyWith(
                    color: palette.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          PrimaryButton(
            label: l10n.detailsViewReceipt,
            icon: Icons.receipt_long_outlined,
            onPressed: () => context.push(origin.receiptPath, extra: tx),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          InfoCard(
            heading: l10n.detailsRecord,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(
                  label: l10n.detailsReference,
                  valueWidget: SelectableText(
                    tx.reference,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: palette.text,
                    ),
                  ),
                ),
                KeyValueRow(
                  label: l10n.detailsStatus,
                  valueWidget: ReceiptStatusBadge(status: tx.receiptStatus),
                ),
                KeyValueRow(
                  label: l10n.detailsDiscountType,
                  value: l10n.discountTypeLong(tx.discountType),
                ),
                KeyValueRow(label: l10n.detailsItems, value: items),
                KeyValueRow(
                  label: l10n.detailsCardUsed,
                  valueWidget: CardTypeBadge(cardType: tx.cardType, long: true),
                ),
                if (store != null)
                  KeyValueRow(
                    label: l10n.detailsStoreType,
                    value: l10n.businessType(store.businessType),
                  ),
                const CardDivider(space: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.support_agent,
                        size: 22,
                        color: palette.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.detailsHelp(l10n.office(tx.cardType)),
                        style: AppTextStyles.body.copyWith(color: palette.text),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          OutlinedAppButton(
            label: origin == DetailsOrigin.home
                ? l10n.detailsBackToHome
                : l10n.detailsBackToHistory,
            icon: Icons.arrow_back,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

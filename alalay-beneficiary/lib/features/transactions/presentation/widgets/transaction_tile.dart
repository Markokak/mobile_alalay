import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/beneficiary_transaction.dart';

/// The store name, or "Store not available" when the API sent none.
String storeNameOf(BuildContext context, BeneficiaryTransaction tx) {
  final store = tx.establishment;
  return store == null || store.name.isEmpty
      ? context.l10n.storeUnknown
      : store.name;
}

/// One purchase in History: store, date, the discount received and a link
/// to the details. The whole card opens the details.
class TransactionCard extends StatelessWidget {
  const TransactionCard({super.key, required this.tx, required this.onTap});

  final BeneficiaryTransaction tx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final store = tx.establishment;
    final storeName = storeNameOf(context, tx);
    final date = ManilaTime.date(tx.createdAt);
    final discount = l10n.amount(tx.discountCentavos);

    return Semantics(
      button: true,
      label:
          '${l10n.historyViewDetailsSemantics(storeName, date)}. '
          '${l10n.historyDiscountReceived}: $discount'
          '${tx.underReview ? '. ${l10n.receiptUnderReview}' : ''}',
      excludeSemantics: true,
      child: Material(
        color: palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: palette.borderSide,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storeName,
                  style: AppTextStyles.subtitle.copyWith(color: palette.text),
                ),
                if (store != null && store.branch.isNotEmpty)
                  Text(
                    store.branch,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  ManilaTime.dateTime(tx.createdAt),
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                if (tx.underReview) ...[
                  const SizedBox(height: 8),
                  ReceiptStatusBadge(status: tx.receiptStatus),
                ],
                const CardDivider(space: 24),
                Text(
                  l10n.historyDiscountReceived,
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      discount,
                      style: tx.discountCentavos == null
                          ? AppTextStyles.bodyStrong.copyWith(
                              color: palette.text,
                            )
                          : AppTextStyles.amount.copyWith(
                              fontSize: 22,
                              color: palette.success,
                            ),
                    ),
                    _LinkLabel(text: l10n.historyViewDetails),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A recent purchase on Home: store, date and the amount saved (or that the
/// discount is not confirmed yet).
class RecentTransactionTile extends StatelessWidget {
  const RecentTransactionTile({
    super.key,
    required this.tx,
    required this.onTap,
  });

  final BeneficiaryTransaction tx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final storeName = storeNameOf(context, tx);
    final date = ManilaTime.date(tx.createdAt);
    final discount = tx.discountCentavos;
    final saved = discount == null
        ? l10n.homeDiscountNotConfirmed
        : l10n.homeSaved(Money.format(discount));

    return Semantics(
      button: true,
      label: '${l10n.homeViewTransactionSemantics(storeName, date)}. $saved',
      excludeSemantics: true,
      child: Material(
        color: palette.tint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: palette.borderSide,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: _AdaptiveRow(
              link: _LinkLabel(text: l10n.view),
              details: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    storeName,
                    style: AppTextStyles.bodyStrong.copyWith(
                      fontSize: 18,
                      color: palette.text,
                    ),
                  ),
                  Text(
                    date,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    saved,
                    style: discount == null
                        ? AppTextStyles.bodyStrong.copyWith(color: palette.text)
                        : AppTextStyles.bodyStrong.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: palette.success,
                          ),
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

/// Details on the left and the link on the right; the link moves under the
/// details when text is large.
class _AdaptiveRow extends StatelessWidget {
  const _AdaptiveRow({required this.details, required this.link});

  final Widget details;
  final Widget link;

  @override
  Widget build(BuildContext context) {
    if (useStackedRows(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [details, const SizedBox(height: 6), link],
      );
    }
    return Row(
      children: [
        Expanded(child: details),
        const SizedBox(width: 8),
        link,
      ],
    );
  }
}

/// Blue link text with a chevron, inside a tappable card. Wraps like text.
class _LinkLabel extends StatelessWidget {
  const _LinkLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.chevron_right, color: palette.primary),
          ),
        ],
      ),
      style: AppTextStyles.button.copyWith(color: palette.primary),
    );
  }
}

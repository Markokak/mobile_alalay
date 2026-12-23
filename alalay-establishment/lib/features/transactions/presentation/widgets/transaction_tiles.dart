import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/id_masker.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/one_line_text.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/discount_transaction.dart';

/// A list card: a tinted header (a day and its discount total) above rows
/// split by thin lines, as in design 15.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.children,
    this.title,
    this.trailing,
    this.note,
  });

  final String? title;
  final String? trailing;

  /// Small line under the header (receipts left out of the total).
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final headerStyle = AppTextStyles.title.copyWith(color: palette.primary);
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Container(
              color: palette.tint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(title!, style: headerStyle),
                        if (trailing != null)
                          Text(trailing!, style: headerStyle),
                      ],
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      note!,
                      style: AppTextStyles.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0 || title != null)
              Divider(
                height: palette.borderWidth,
                thickness: palette.borderWidth,
                color: palette.border.withValues(alpha: 0.6),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One discount in a list (design 15): who, when, the reference, the card
/// type and the amounts ("For review" for an amount that is not known yet).
/// "Needs review" is a badge with an icon and words.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    required this.onTap,
    this.showDate = false,
  });

  final DiscountTransaction tx;
  final VoidCallback onTap;

  /// Date and time instead of the time only (lists not grouped by day).
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final name = AppConfig.showCardholderName ? tx.cardholderName : null;
    final when = showDate
        ? ManilaTime.dateTime(tx.createdAt)
        : ManilaTime.time(tx.createdAt);
    final maskedSemantics = l10n.maskedNumberSemantics(
      IdMasker.visibleTail(tx.cardholderId),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name ?? tx.cardholderId,
          semanticsLabel: name == null
              ? '${l10n.resultCardNumber}: $maskedSemantics'
              : null,
          style: AppTextStyles.value.copyWith(color: palette.text),
        ),
        const SizedBox(height: 2),
        Text(
          '$when · ${tx.reference}',
          style: AppTextStyles.body.copyWith(color: palette.textSecondary),
        ),
        if (name != null)
          Text(
            tx.cardholderId,
            semanticsLabel: '${l10n.resultCardNumber}: $maskedSemantics',
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            CardTypeBadge(cardType: tx.cardType),
            if (tx.needsReview) ReceiptStatusBadge(status: tx.receiptStatus),
          ],
        ),
      ],
    );
    final missing = l10n.valueForReview;
    final total = tx.totalCentavos;
    final discount = tx.discountCentavos;
    final unknown = AppTextStyles.bodyStrong.copyWith(
      color: palette.textSecondary,
    );
    final stacked = useStackedRows(context);
    final amounts = Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        if (total == null && discount == null)
          // Once, not one time for each amount.
          Text(
            missing,
            semanticsLabel:
                '${l10n.labelPurchase}, ${l10n.labelDiscount}: $missing',
            style: unknown,
          )
        else ...[
          Text(
            l10n.amountOr(total, missing),
            semanticsLabel:
                '${l10n.labelPurchase}: ${l10n.amountOr(total, missing)}',
            style: total == null
                ? unknown
                : AppTextStyles.value.copyWith(color: palette.text),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.discountOr(discount, missing),
            semanticsLabel:
                '${l10n.labelDiscount}: ${l10n.amountOr(discount, missing)}',
            style: discount == null
                ? unknown
                : AppTextStyles.bodyStrong.copyWith(color: palette.success),
          ),
        ],
      ],
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [details, const SizedBox(height: 8), amounts],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: details),
                      const SizedBox(width: 12),
                      amounts,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// One receipt in the Receipts tab (design 14): reference, cardholder, date
/// and time, and the OR number only when the record has one.
class ReceiptTile extends StatelessWidget {
  const ReceiptTile({super.key, required this.tx, required this.onTap});

  final DiscountTransaction tx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final name = AppConfig.showCardholderName ? tx.cardholderName : null;
    final orNumber = tx.receiptNumber;
    final when = [
      ManilaTime.dateTime(tx.createdAt),
      if (orNumber != null) l10n.receiptOrNumber(orNumber),
    ].join(' · ');

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 66,
                  decoration: BoxDecoration(
                    color: palette.tint,
                    borderRadius: BorderRadius.circular(AppDimens.radiusInput),
                    border: Border.fromBorderSide(palette.borderSide),
                  ),
                  child: Icon(
                    Icons.receipt_long_outlined,
                    color: palette.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OneLineText(
                        tx.reference,
                        style: AppTextStyles.value.copyWith(
                          color: palette.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        name ?? tx.cardholderId,
                        semanticsLabel: name == null
                            ? '${l10n.resultCardNumber}: '
                                  '${l10n.maskedNumberSemantics(IdMasker.visibleTail(tx.cardholderId))}'
                            : null,
                        style: AppTextStyles.body.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        when,
                        style: AppTextStyles.body.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      if (tx.needsReview) ...[
                        const SizedBox(height: 8),
                        ReceiptStatusBadge(status: tx.receiptStatus),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain message inside a list card (nothing today, nothing matches).
class ListNotice extends StatelessWidget {
  const ListNotice({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InfoCard(
      child: Row(
        children: [
          Icon(
            icon ?? Icons.inbox_outlined,
            color: palette.textSecondary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

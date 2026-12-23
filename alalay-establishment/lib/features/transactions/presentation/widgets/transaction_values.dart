import 'package:flutter/material.dart';

import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../l10n/l10n.dart';
import '../../../receipt/domain/ocr_result.dart';
import '../../domain/discount_transaction.dart';

/// Rows with the values of a receipt: purchase amount, discount, discount
/// type and, when given, the item categories. A value that is not known
/// reads "For review" (or [unknown]), never ₱0.00.
class TransactionValues extends StatelessWidget {
  const TransactionValues({
    super.key,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    this.categories,
    this.needsReview = true,
    this.unknown,
  });

  TransactionValues.of(
    DiscountTransaction tx, {
    Key? key,
    bool withCategories = true,
  }) : this(
         key: key,
         totalCentavos: tx.totalCentavos,
         discountCentavos: tx.discountCentavos,
         discountType: tx.discountType,
         categories: withCategories ? tx.itemCategories : null,
         needsReview: tx.needsReview,
       );

  final int? totalCentavos;
  final int? discountCentavos;
  final DiscountType? discountType;

  /// Null leaves the row out.
  final List<ItemCategory>? categories;

  /// False for a record that waits for nothing: a missing value then reads
  /// "Not set".
  final bool needsReview;

  /// Other words for a missing value.
  final String? unknown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final missing =
        unknown ?? (needsReview ? l10n.valueForReview : l10n.notSet);
    final type = discountType;
    final kinds = categories;
    return Column(
      children: [
        KeyValueRow(
          label: l10n.labelPurchase,
          value: l10n.amountOr(totalCentavos, missing),
        ),
        KeyValueRow(
          label: l10n.labelDiscount,
          value: l10n.discountOr(discountCentavos, missing),
        ),
        KeyValueRow(
          label: l10n.labelDiscountType,
          value: type == null ? missing : null,
          valueWidget: type == null ? null : DiscountTypeBadge(type: type),
        ),
        if (kinds != null)
          KeyValueRow(
            label: l10n.labelCategories,
            value: kinds.isEmpty ? missing : l10n.categories(kinds),
          ),
      ],
    );
  }
}

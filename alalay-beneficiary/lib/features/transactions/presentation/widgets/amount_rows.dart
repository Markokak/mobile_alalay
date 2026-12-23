import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/beneficiary_transaction.dart';

/// Purchase amount and discount of one purchase, for the details and the
/// digital receipt.
class AmountRows extends StatelessWidget {
  const AmountRows(this.tx, {super.key});

  final BeneficiaryTransaction tx;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final discount = tx.discountCentavos;
    final type = tx.discountType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeyValueRow(
          label: l10n.detailsPurchaseAmount,
          value: l10n.amount(tx.totalCentavos),
        ),
        KeyValueRow(
          label: type == null
              ? l10n.historyDiscountReceived
              : l10n.detailsDiscount(l10n.discountType(type)),
          value: discount == null
              ? l10n.notConfirmed
              : '\u2212${Money.format(discount)}',
          valueStyle: discount == null
              ? null
              : AppTextStyles.bodyStrong.copyWith(
                  color: context.palette.success,
                ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/alalay_logo.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../domain/beneficiary_transaction.dart';
import 'widgets/transaction_tile.dart';

/// A digital receipt drawn from the saved transaction. It is not an official
/// receipt: no cashier name, receipt (OR) number or signature, which the API
/// does not send to cardholders.
class DigitalReceiptScreen extends StatelessWidget {
  const DigitalReceiptScreen({super.key, required this.transaction});

  final BeneficiaryTransaction? transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final tx = transaction;
    if (tx == null) {
      return AppScaffold(
        title: l10n.receiptTitle,
        onBack: () => context.pop(),
        body: EmptyView(
          icon: Icons.receipt_long_outlined,
          title: l10n.detailsMissing,
        ),
      );
    }

    final store = tx.establishment;
    final items = tx.itemCategories.isEmpty
        ? l10n.receiptNoItems
        : tx.itemCategories.map(l10n.category).join(', ');
    final centered = TextAlign.center;

    final paper = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AlalayLogo(AlalayLogoAsset.full, height: 72)),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                l10n.receiptTitle,
                textAlign: centered,
                style: AppTextStyles.title.copyWith(color: palette.primary),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.receiptNotOfficial,
              textAlign: centered,
              style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
            ),
            const _DashedDivider(),
            Text(
              storeNameOf(context, tx),
              textAlign: centered,
              style: AppTextStyles.subtitle.copyWith(color: palette.text),
            ),
            if (store != null && store.branch.isNotEmpty)
              Text(
                l10n.detailsBranch(store.branch),
                textAlign: centered,
                style: AppTextStyles.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            const _DashedDivider(),
            KeyValueRow(
              label: l10n.receiptDateTime,
              value: ManilaTime.dateTime(tx.createdAt),
            ),
            KeyValueRow(label: l10n.receiptItems, value: items),
            const _DashedDivider(),
            KeyValueRow(
              label: l10n.detailsPurchaseAmount,
              value: Money.format(tx.totalCentavos),
            ),
            KeyValueRow(
              label: l10n.detailsDiscount(l10n.discountType(tx.discountType)),
              value: '\u2212${Money.format(tx.discountCentavos)}',
              valueStyle: AppTextStyles.bodyStrong.copyWith(
                color: palette.success,
              ),
            ),
            KeyValueRow(
              label: l10n.detailsAmountPaid,
              labelStyle: AppTextStyles.bodyStrong.copyWith(
                color: palette.text,
              ),
              value: Money.format(tx.paidCentavos),
              valueStyle: AppTextStyles.amount.copyWith(color: palette.primary),
            ),
            const _DashedDivider(),
            KeyValueRow(
              label: l10n.receiptCardType,
              value: l10n.cardTypeLong(tx.cardType),
            ),
            KeyValueRow(
              label: l10n.receiptReference,
              valueWidget: SelectableText(
                tx.reference,
                style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
              ),
            ),
            const _DashedDivider(),
            Text(
              l10n.receiptMadeFrom,
              textAlign: centered,
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
            ),
          ],
        ),
      ),
    );

    return AppScaffold(
      title: l10n.receiptTitle,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(AppDimens.radiusCard),
            ),
            child: Padding(padding: const EdgeInsets.all(12), child: paper),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          OutlinedAppButton(
            label: l10n.back,
            icon: Icons.arrow_back,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

/// A dashed line between receipt sections.
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: CustomPaint(
        size: const Size.fromHeight(1),
        painter: _DashPainter(
          color: palette.border,
          width: palette.borderWidth,
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter({required this.color, required this.width});

  final Color color;
  final double width;

  static const double _dash = 6;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += _dash + _gap) {
      final end = (x + _dash).clamp(0, size.width).toDouble();
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.width != width;
}

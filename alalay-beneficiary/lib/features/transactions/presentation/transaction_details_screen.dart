import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../domain/beneficiary_transaction.dart';

/// Details of one purchase, from the History list (the API has no
/// single-transaction endpoint for cardholders).
class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final BeneficiaryTransaction? transaction;

  static String categoryLabel(String category) => switch (category) {
    'medicine' => 'Medicine',
    'bnpc' => 'Basic necessities (BNPC)',
    'food' => 'Food',
    'general' => 'General goods',
    _ => category,
  };

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    if (tx == null) {
      return AppScaffold(
        title: 'Purchase',
        onBack: () => context.pop(),
        body: const EmptyView(
          icon: Icons.receipt_long_outlined,
          title: 'Open this purchase from History',
        ),
      );
    }
    final store = tx.establishment;
    return AppScaffold(
      title: 'Purchase',
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tx.receiptStatus == ReceiptStatus.needsReview) ...[
            const StatusBanner(
              tone: BannerTone.warning,
              title: 'Under review',
              message:
                  'OSCA or PDAO staff will check this receipt. Your '
                  'discount stays recorded.',
            ),
            const SizedBox(height: 12),
          ],
          InfoCard(
            heading: 'Store',
            child: Column(
              children: [
                KeyValueRow(
                  label: 'Store',
                  value: store?.name ?? 'Not available',
                ),
                if (store != null && store.branch.isNotEmpty)
                  KeyValueRow(label: 'Branch', value: store.branch),
                if (store != null)
                  KeyValueRow(label: 'Type', value: store.businessTypeLabel),
                KeyValueRow(
                  label: 'Date and time',
                  value: ManilaTime.dateTime(tx.createdAt),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InfoCard(
            heading: 'Amounts',
            child: Column(
              children: [
                KeyValueRow(
                  label: 'Total',
                  value: Money.format(tx.totalCentavos),
                ),
                KeyValueRow(
                  label: 'Discount',
                  value: Money.format(tx.discountCentavos),
                ),
                KeyValueRow(
                  label: 'You paid',
                  value: Money.format(tx.paidCentavos),
                  valueStyle: AppTextStyles.subtitle,
                ),
                KeyValueRow(
                  label: 'Discount type',
                  value: tx.discountType.label,
                ),
                if (tx.itemCategories.isNotEmpty)
                  KeyValueRow(
                    label: 'Items',
                    value: tx.itemCategories.map(categoryLabel).join(', '),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InfoCard(
            heading: 'Record',
            child: Column(
              children: [
                KeyValueRow(
                  label: 'Reference number',
                  valueWidget: SelectableText(
                    tx.reference,
                    style: AppTextStyles.bodyStrong,
                  ),
                ),
                KeyValueRow(
                  label: 'Card used',
                  valueWidget: CardTypeBadge(cardType: tx.cardType, long: true),
                ),
                KeyValueRow(label: 'Status', value: tx.receiptStatus.label),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../verify/presentation/verification_flow.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tx = ref.watch(verificationFlowProvider.select((s) => s.saved));
    if (tx == null) return const SizedBox.shrink();

    void newVerification() {
      ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
      context.go('/verify');
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) newVerification();
      },
      child: AppScaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            const Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.successBackground,
                child: Icon(
                  Icons.check_rounded,
                  size: 52,
                  color: AppColors.successForeground,
                  semanticLabel: 'Saved',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                'Saved',
                textAlign: TextAlign.center,
                style: AppTextStyles.display,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              tx.reference,
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitle.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            InfoCard(
              heading: 'Summary',
              child: Column(
                children: [
                  KeyValueRow(label: 'ID number', value: tx.cardholderId),
                  KeyValueRow(
                    label: 'Card type',
                    valueWidget: CardTypeBadge(cardType: tx.cardType),
                  ),
                  KeyValueRow(
                    label: 'Total',
                    value: Money.format(tx.totalCentavos),
                  ),
                  KeyValueRow(
                    label: 'Discount',
                    value: '− ${Money.format(tx.discountCentavos)}',
                    valueStyle: AppTextStyles.bodyStrong.copyWith(
                      color: AppColors.successForeground,
                    ),
                  ),
                  KeyValueRow(
                    label: 'Receipt status',
                    valueWidget: tx.receiptStatus == ReceiptStatus.needsReview
                        ? AppBadge.needsReview()
                        : const AppBadge(
                            label: 'Recorded',
                            background: AppColors.successBackground,
                            foreground: AppColors.successForeground,
                          ),
                  ),
                  KeyValueRow(label: 'Cashier', value: tx.cashierName),
                  KeyValueRow(
                    label: 'Date and time',
                    value: AppDates.dateTime(tx.createdAt),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: 'New verification',
              icon: Icons.qr_code_scanner,
              onPressed: newVerification,
            ),
            const SizedBox(height: 10),
            OutlinedAppButton(
              label: 'Go to history',
              icon: Icons.receipt_long_outlined,
              onPressed: () {
                ref.read(verificationFlowProvider.notifier).reset();
                context.go('/transactions');
              },
            ),
          ],
        ),
      ),
    );
  }
}

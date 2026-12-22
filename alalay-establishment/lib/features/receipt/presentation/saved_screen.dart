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
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../verify/presentation/verification_flow.dart';

/// Step 4 (design 11): the record is saved. Shows "Needs review" when it
/// applies and the server's flags as information (they never block). The
/// design's "Attach receipt" and "Skip for now" are gone: the photo was
/// saved with the record.
class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  // Kept while the page closes after the flow was reset.
  DiscountTransaction? _tx;
  bool _photoPending = false;

  @override
  void initState() {
    super.initState();
    final flow = ref.read(verificationFlowProvider);
    _tx = flow.saved;
    _photoPending = flow.photoPending;
  }

  void _verifyAnother() {
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    context.go(VerifyRoutes.root);
  }

  void _viewDetails(String reference) {
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    context.go(TransactionRoutes.details(reference));
  }

  @override
  Widget build(BuildContext context) {
    final tx = _tx;
    if (tx == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final name = AppConfig.showCardholderName ? tx.cardholderName : null;

    final notices = <Widget>[
      if (tx.needsReview)
        StatusBanner(
          tone: BannerTone.warning,
          icon: Icons.flag_outlined,
          title: l10n.receiptNeedsReview,
          message: l10n.savedNeedsReviewBody,
        ),
      for (final flag in tx.flags)
        StatusBanner(
          tone: BannerTone.info,
          title: l10n.flagTitle(flag),
          message: l10n.flagBody(flag),
        ),
      if (_photoPending)
        StatusBanner(
          tone: BannerTone.info,
          icon: Icons.cloud_upload_outlined,
          title: l10n.savedPhotoPendingTitle,
          message: l10n.savedPhotoPending,
        ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _verifyAnother();
      },
      child: AppScaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResultBanner(
              tone: BannerTone.success,
              icon: Icons.check,
              title: l10n.savedTitle,
              message: l10n.savedReference(tx.reference),
            ),
            for (final notice in notices) ...[
              const SizedBox(height: 12),
              notice,
            ],
            const SizedBox(height: 16),
            InfoCard(
              heading: l10n.savedSummary,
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
                  const CardDivider(space: 8),
                  KeyValueRow(
                    label: l10n.labelDateTime,
                    value: ManilaTime.dateTime(tx.createdAt),
                  ),
                  KeyValueRow(label: l10n.labelCashier, value: tx.cashierName),
                ],
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: l10n.resultVerifyAnother,
              icon: Icons.qr_code_scanner,
              onPressed: _verifyAnother,
            ),
            const SizedBox(height: 12),
            OutlinedAppButton(
              label: l10n.viewDetails,
              icon: Icons.receipt_long_outlined,
              onPressed: () => _viewDetails(tx.reference),
            ),
          ],
        ),
      ),
    );
  }
}

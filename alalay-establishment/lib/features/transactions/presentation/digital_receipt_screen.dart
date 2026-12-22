import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/photo_zoom_dialog.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../domain/discount_transaction.dart';
import 'transaction_details_screen.dart';
import 'widgets/receipt_photo.dart';

/// Digital receipt (design 16): the real receipt photo from the API, with
/// pinch zoom, instead of the drawn receipt, and the linked transaction
/// below it.
class DigitalReceiptScreen extends ConsumerWidget {
  const DigitalReceiptScreen({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final details = ref.watch(transactionDetailsProvider(reference));

    return AppScaffold(
      title: l10n.receiptTitle,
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
            : _Receipt(tx: tx),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.tx});

  final DiscountTransaction tx;

  static const double _photoHeight = 440;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final name = AppConfig.showCardholderName ? tx.cardholderName : null;
    final orNumber = tx.receiptNumber;
    final path = tx.receiptImagePath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.primary,
            borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          ),
          child: path == null
              ? ColoredBox(
                  color: palette.card,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.receiptPhotoMissing,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimens.radiusInput),
                  child: ColoredBox(
                    color: palette.card,
                    child: SizedBox(
                      height: _photoHeight,
                      child: ReceiptPhoto(
                        path: path,
                        loadedBuilder: (photo) => ZoomablePhoto(
                          height: _photoHeight,
                          semanticLabel: l10n.previewPhotoSemantics,
                          tapHint: l10n.checkViewPhoto,
                          zoomed: ReceiptPhoto(path: path),
                          child: photo,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        InfoCard(
          heading: l10n.receiptLinked,
          child: Column(
            children: [
              KeyValueRow(label: l10n.labelReference, value: tx.reference),
              if (orNumber != null)
                KeyValueRow(label: l10n.labelOrNumber, value: orNumber),
              if (name != null)
                KeyValueRow(label: l10n.resultCardholder, value: name),
              KeyValueRow(
                label: l10n.resultCardNumber,
                value: tx.cardholderId,
                semanticValue: l10n.maskedNumberSemantics(
                  IdMasker.visibleTail(tx.cardholderId),
                ),
              ),
              KeyValueRow(
                label: l10n.resultCardType,
                valueWidget: CardTypeBadge(cardType: tx.cardType),
              ),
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
              if (tx.needsReview)
                KeyValueRow(
                  label: l10n.labelStatus,
                  valueWidget: ReceiptStatusBadge(status: tx.receiptStatus),
                ),
              KeyValueRow(
                label: l10n.labelDateTime,
                value: ManilaTime.dateTime(tx.createdAt),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

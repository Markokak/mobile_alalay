import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/id_masker.dart';
import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/photo_zoom_dialog.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../../verify/domain/cardholder.dart';

/// The tinted box at the top of the receipt steps (designs 12 and 13): who
/// the receipt is for. The card number is masked.
class CardholderStrip extends StatelessWidget {
  const CardholderStrip({super.key, required this.cardholder});

  final Cardholder cardholder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final masked = IdMasker.mask(cardholder.idNumber);
    final name = AppConfig.showCardholderName ? cardholder.displayName : null;
    final type = l10n.cardTypeLong(cardholder.cardType);
    final semantics = [
      ?name,
      l10n.cardTypeSemantics(type),
      '${l10n.resultCardNumber}: '
          '${l10n.maskedNumberSemantics(IdMasker.visibleTail(masked))}',
    ].join('. ');

    return Semantics(
      container: true,
      label: semantics,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        decoration: BoxDecoration(
          color: palette.tint,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          border: Border.fromBorderSide(palette.borderSide),
        ),
        child: Row(
          children: [
            Icon(Icons.receipt_long_outlined, color: palette.primary, size: 30),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? masked,
                    style: AppTextStyles.value.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CardTypeBadge(cardType: cardholder.cardType),
                      if (name != null)
                        Text(
                          masked,
                          style: AppTextStyles.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Changed by cashier" next to a value the cashier corrected. Has an icon
/// and words, so it never relies on color.
class ChangedMarker extends StatelessWidget {
  const ChangedMarker({super.key});

  @override
  Widget build(BuildContext context) => AppBadge(
    label: context.l10n.checkCorrected,
    tone: BannerTone.warning,
    icon: Icons.edit_outlined,
  );
}

/// The receipt photo from a file on this phone. Shows a plain notice when
/// the file is gone.
class ReceiptPhotoImage extends StatelessWidget {
  const ReceiptPhotoImage({
    super.key,
    required this.path,
    this.fit = BoxFit.contain,
  });

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Image.file(
      File(path),
      fit: fit,
      semanticLabel: context.l10n.previewPhotoSemantics,
      errorBuilder: (context, _, _) => Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 48,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}

/// Opens the photo full screen with pinch zoom.
Future<void> showReceiptPhotoDialog(BuildContext context, String path) =>
    showPhotoZoomDialog(context, child: ReceiptPhotoImage(path: path));

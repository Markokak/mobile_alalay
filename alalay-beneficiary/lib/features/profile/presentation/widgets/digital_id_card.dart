import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/widgets/alalay_logo.dart';
import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/one_line_text.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/cardholder_profile.dart';

/// The holder's digital card: name, card type, masked card number, expiry,
/// status, issuing office and the QR area. Marked as a sample card.
class DigitalIdCard extends StatelessWidget {
  const DigitalIdCard({
    super.key,
    required this.profile,
    required this.qr,
    this.now,
  });

  final CardholderProfile profile;

  /// The QR area: a QR code, or its loading or error message.
  final Widget qr;

  /// For tests; the current time otherwise.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final state = profile.state(now);
    final expiry = profile.expiryDate;

    final expiryFact = LabeledValue(
      label: state == CardState.expired && expiry != null
          ? l10n.cardExpiredOnLabel
          : l10n.cardValidUntilLabel,
      value: expiry == null
          ? l10n.cardNoExpiry
          : ManilaTime.calendarDate(expiry),
    );
    final statusFact = Semantics(
      label: '${l10n.cardStatusLabel}: ${l10n.cardState(state)}',
      excludeSemantics: true,
      child: LabeledValue(
        label: l10n.cardStatusLabel,
        valueWidget: Align(
          alignment: Alignment.centerLeft,
          child: CardStateBadge(state: state),
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 10,
            decoration: BoxDecoration(gradient: palette.headerGradient),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const AlalayLogo(
                      AlalayLogoAsset.symbol,
                      height: 34,
                      semanticLabel: null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.cardTitle,
                          style: AppTextStyles.subtitle.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppBadge(
                    label: l10n.cardSampleBadge,
                    tone: BannerTone.info,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InitialsAvatar(initials: profile.initials),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName,
                            style: AppTextStyles.title.copyWith(
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          CardTypeBadge(cardType: profile.cardType),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                LabeledValue(
                  label: l10n.cardNumberLabel,
                  valueWidget: OneLineText(
                    profile.idNumberMasked,
                    style: AppTextStyles.subtitle.copyWith(
                      color: palette.text,
                      letterSpacing: 1,
                    ),
                  ),
                  semanticValue: l10n.cardNumberSemantics(
                    profile.idNumberMasked,
                  ),
                ),
                const SizedBox(height: 16),
                if (useStackedRows(context)) ...[
                  expiryFact,
                  const SizedBox(height: 16),
                  statusFact,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: expiryFact),
                      const SizedBox(width: 16),
                      Expanded(child: statusFact),
                    ],
                  ),
                const SizedBox(height: 16),
                LabeledValue(
                  label: l10n.cardIssuedByLabel,
                  value: l10n.officeLong(profile.cardType),
                  valueStyle: AppTextStyles.bodyStrong.copyWith(
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 20),
                qr,
                const SizedBox(height: 16),
                Text(
                  l10n.cardSampleNote,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The QR code inside a bordered white box, centered on the card.
class QrFrame extends StatelessWidget {
  const QrFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          // Always white, in every theme: scanners need dark squares on a
          // light quiet zone (see CardQrSpec).
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          border: Border.fromBorderSide(palette.borderSide),
        ),
        child: child,
      ),
    );
  }
}

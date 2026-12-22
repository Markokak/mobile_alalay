import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/card_type_style.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/widgets/alalay_header.dart';
import '../../domain/cardholder_profile.dart';
import 'card_qr_code.dart';

/// The cardholder's digital card: name, masked ID, card type, barangay,
/// status and the QR code. The registry holds no photo, so initials are
/// shown instead.
class DigitalIdCard extends StatelessWidget {
  const DigitalIdCard({
    super.key,
    required this.profile,
    required this.qr,
    this.onShowFullScreen,
  });

  final CardholderProfile profile;

  /// The QR area: a [CardQrCode], or a loading or error message.
  final Widget qr;
  final VoidCallback? onShowFullScreen;

  @override
  Widget build(BuildContext context) {
    final style = CardTypeStyle.of(profile.cardType);
    final onCard = AppTextStyles.body.copyWith(color: Colors.white);
    final inactive = profile.status == CardStatus.inactive;

    return Container(
      decoration: BoxDecoration(
        gradient: style.gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AlalayLogo(size: 18),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  profile.cardType.label,
                  style: AppTextStyles.badge.copyWith(color: style.foreground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  child: Text(
                    profile.initials,
                    style: AppTextStyles.title.copyWith(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: AppTextStyles.title.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Semantics(
                      label: 'ID number, masked: ${profile.idNumberMasked}',
                      excludeSemantics: true,
                      child: Text(
                        profile.idNumberMasked,
                        style: AppTextStyles.subtitle.copyWith(
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              _Fact(label: 'Barangay', value: profile.barangay, style: onCard),
              _Fact(
                label: 'Status',
                value: profile.status.label,
                style: onCard,
                icon: inactive ? Icons.block : Icons.verified,
              ),
              if (profile.claimedAt != null)
                _Fact(
                  label: 'Activated',
                  value: ManilaTime.date(profile.claimedAt!),
                  style: onCard,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Column(
              children: [
                if (inactive)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'This card is inactive in ALALAY, so stores cannot give '
                      'the discount through the app. Contact OSCA or PDAO.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.errorForeground,
                      ),
                    ),
                  ),
                qr,
                const SizedBox(height: 4),
                Text(
                  'Show this to the cashier',
                  style: AppTextStyles.muted,
                  textAlign: TextAlign.center,
                ),
                if (onShowFullScreen != null)
                  TextButton.icon(
                    onPressed: onShowFullScreen,
                    icon: const Icon(Icons.fullscreen),
                    label: const Text('Show full screen'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    required this.style,
    this.icon,
  });

  final String label;
  final String value;
  final TextStyle style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTextStyles.label.copyWith(color: Colors.white70),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 4),
              ],
              Text(value, style: style.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../features/transactions/domain/discount_transaction.dart';
import '../../features/verify/domain/cardholder.dart';
import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'status_banner.dart';

/// Small rounded label. Badges always carry words; color is never the only
/// signal.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    required this.tone,
    this.semanticLabel,
    this.icon,
  });

  final String label;
  final BannerTone tone;
  final String? semanticLabel;

  /// Drawn before the label (the review badge has one).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = ToneColors.of(context, tone);
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
          border: Border.all(color: colors.foreground),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: colors.foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.badge.copyWith(color: colors.foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Senior Citizen in the success colors, PWD in the warning colors, as in
/// the Beneficiary App.
class CardTypeBadge extends StatelessWidget {
  const CardTypeBadge({super.key, required this.cardType, this.long = false});

  final CardType cardType;

  /// "Person with Disability" instead of "PWD".
  final bool long;

  static BannerTone toneOf(CardType type) => switch (type) {
    CardType.sc => BannerTone.success,
    CardType.pwd => BannerTone.warning,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = long ? l10n.cardTypeLong(cardType) : l10n.cardType(cardType);
    return AppBadge(
      label: label,
      tone: toneOf(cardType),
      semanticLabel: l10n.cardTypeSemantics(l10n.cardTypeLong(cardType)),
    );
  }
}

/// "Recorded" or "Needs review". Needs review also has an icon.
class ReceiptStatusBadge extends StatelessWidget {
  const ReceiptStatusBadge({super.key, required this.status});

  final ReceiptStatus status;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: context.l10n.receiptStatus(status),
    tone: status == ReceiptStatus.ok ? BannerTone.success : BannerTone.warning,
    icon: status == ReceiptStatus.needsReview
        ? Icons.fact_check_outlined
        : null,
  );
}

class DiscountTypeBadge extends StatelessWidget {
  const DiscountTypeBadge({super.key, required this.type});

  final DiscountType type;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppBadge(
      label: l10n.discountType(type),
      tone: BannerTone.info,
      semanticLabel: l10n.discountTypeLong(type),
    );
  }
}

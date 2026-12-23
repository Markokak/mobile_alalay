import 'package:flutter/material.dart';

import '../../../../core/utils/manila_time.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/cardholder_profile.dart';

/// Valid until a date, or why the card cannot be used and which office to
/// contact.
class CardStatusBox extends StatelessWidget {
  const CardStatusBox({super.key, required this.profile});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final office = l10n.office(profile.cardType);
    final expiry = profile.expiryDate;
    return switch (profile.state()) {
      CardState.valid => StatusBanner(
        tone: BannerTone.success,
        icon: Icons.verified,
        title: l10n.cardValidTitle,
        message: expiry == null
            ? l10n.cardNoExpiryLine
            : l10n.cardValidUntil(ManilaTime.calendarDate(expiry)),
      ),
      CardState.expired => StatusBanner(
        tone: BannerTone.error,
        icon: Icons.event_busy,
        title: l10n.cardExpiredTitle,
        message: [
          if (expiry != null)
            '${l10n.cardExpiredOn(ManilaTime.calendarDate(expiry))}.',
          l10n.cardExpiredBody(office),
        ].join(' '),
      ),
      CardState.inactive => StatusBanner(
        tone: BannerTone.warning,
        icon: Icons.block,
        title: l10n.cardInactiveTitle,
        message: l10n.cardInactiveBody(office),
      ),
      CardState.revoked => StatusBanner(
        tone: BannerTone.error,
        icon: Icons.block,
        title: l10n.cardRevokedTitle,
        message: l10n.cardRevokedBody(office),
      ),
    };
  }
}

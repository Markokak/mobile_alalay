import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/widgets/card_type_badge.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/one_line_text.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/cardholder_profile.dart';

/// What My Card and Profile show about the card, one fact each.

class CardStatusFact extends StatelessWidget {
  const CardStatusFact(this.profile, {super.key});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = profile.state();
    return LabeledValue(
      label: l10n.cardStatusLabel,
      valueWidget: Align(
        alignment: Alignment.centerLeft,
        child: CardStateBadge(state: state),
      ),
      semanticValue: l10n.cardState(state),
    );
  }
}

class CardExpiryFact extends StatelessWidget {
  const CardExpiryFact(this.profile, {super.key});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final expiry = profile.expiryDate;
    return LabeledValue(
      label: switch (profile.state()) {
        CardState.valid => l10n.cardValidUntilLabel,
        CardState.expired when expiry != null => l10n.cardExpiredOnLabel,
        // An inactive or revoked card is not valid until any date.
        _ => l10n.cardExpiryLabel,
      },
      value: expiry == null
          ? l10n.cardNoExpiry
          : ManilaTime.calendarDate(expiry),
    );
  }
}

/// The masked ID number: only the last three digits can be read.
class CardNumberFact extends StatelessWidget {
  const CardNumberFact(this.profile, {super.key});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final masked = profile.idNumberMasked;
    return LabeledValue(
      label: l10n.cardNumberLabel,
      valueWidget: OneLineText(
        masked,
        style: AppTextStyles.subtitle.copyWith(
          color: context.palette.text,
          letterSpacing: 1,
        ),
      ),
      semanticValue: l10n.cardNumberSemantics(masked.split('*').last),
    );
  }
}

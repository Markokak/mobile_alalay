import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/card_type.dart';

/// The discounts this card type is entitled to. The BNPC cap comes from the
/// server when known, otherwise from [AppConfig].
class DiscountRulesCard extends StatelessWidget {
  const DiscountRulesCard({
    super.key,
    required this.cardType,
    this.capCentavos,
  });

  final CardType cardType;
  final int? capCentavos;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cap = Money.format(
      capCentavos ?? AppConfig.bnpcWeeklyCapDiscountCentavos,
    );
    final purchases = Money.format(AppConfig.bnpcWeeklyCapPurchasesCentavos);
    return InfoCard(
      heading: l10n.rulesTitle,
      child: Column(
        children: [
          _Rule(
            icon: Icons.local_offer_outlined,
            text: l10n.specialDiscountRule(cardType),
          ),
          const SizedBox(height: 12),
          _Rule(
            icon: Icons.shopping_basket_outlined,
            text: l10n.rulesBnpc(cap, purchases),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: palette.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body.copyWith(color: palette.text),
          ),
        ),
      ],
    );
  }
}

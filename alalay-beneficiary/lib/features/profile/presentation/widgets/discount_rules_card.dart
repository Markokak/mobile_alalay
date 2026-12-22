import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/card_type_style.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/info_card.dart';
import '../../domain/card_type.dart';

/// The discounts this card type is entitled to. Texts live in [AppConfig];
/// the BNPC cap comes from the server when known.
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
    final style = CardTypeStyle.of(cardType);
    final cap = Money.format(
      capCentavos ?? AppConfig.bnpcWeeklyCapDiscountCentavos,
    );
    final purchases = Money.format(AppConfig.bnpcWeeklyCapPurchasesCentavos);
    return InfoCard(
      heading: 'Your discounts',
      child: Column(
        children: [
          _Rule(
            icon: Icons.local_offer_outlined,
            color: style.foreground,
            text: AppConfig.specialDiscountRule(cardType),
          ),
          const SizedBox(height: 10),
          _Rule(
            icon: Icons.shopping_basket_outlined,
            color: style.foreground,
            text: AppConfig.bnpcRule(cap, purchases),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    );
  }
}

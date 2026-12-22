import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/card_type_style.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/info_card.dart';
import '../../domain/bnpc_week.dart';
import '../../domain/card_type.dart';

/// This week's BNPC (5%) discount: used, remaining and the cap, all from the
/// server.
class BnpcWeekCard extends StatelessWidget {
  const BnpcWeekCard({super.key, required this.week, required this.cardType});

  final BnpcWeek week;
  final CardType cardType;

  @override
  Widget build(BuildContext context) {
    final style = CardTypeStyle.of(cardType);
    final remaining = Money.format(week.remainingCentavos);
    final used = Money.format(week.usedCentavos);
    final cap = Money.format(week.capCentavos);

    return InfoCard(
      heading: 'BNPC discount this week',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ManilaTime.weekRange(week.weekStart, week.weekEnd),
            style: AppTextStyles.muted,
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '$remaining of $cap left this week',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(remaining, style: AppTextStyles.statValue),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('left of $cap', style: AppTextStyles.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: week.usedFraction,
              minHeight: 10,
              backgroundColor: style.background,
              color: week.isCapReached
                  ? AppColors.warningForeground
                  : style.foreground,
              semanticsLabel: 'Weekly BNPC discount used',
              semanticsValue: '$used of $cap',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Used $used in ${week.transactionCount} '
            '${week.transactionCount == 1 ? 'purchase' : 'purchases'}',
            style: AppTextStyles.body,
          ),
          if (week.isCapReached) ...[
            const SizedBox(height: 8),
            Text(
              'You have reached this week\'s BNPC limit. The 20% discount '
              'still applies where it is allowed.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.warningForeground,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Resets on ${ManilaTime.date(week.weekEnd)}.',
            style: AppTextStyles.muted,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/bnpc_week.dart';

/// This week's BNPC (5%) discount: used, remaining and the cap, all from the
/// server. The week runs Monday to Sunday, Manila time.
class BnpcWeekCard extends StatelessWidget {
  const BnpcWeekCard({super.key, required this.week});

  final BnpcWeek week;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final remaining = Money.format(week.remainingCentavos);
    final used = Money.format(week.usedCentavos);
    final cap = Money.format(week.capCentavos);

    return InfoCard(
      heading: l10n.bnpcTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ManilaTime.weekRange(week.weekStart, week.weekEnd),
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: l10n.bnpcRemainingSemantics(remaining, cap),
            excludeSemantics: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text(
                  remaining,
                  style: AppTextStyles.amountLarge.copyWith(
                    color: palette.primary,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    l10n.bnpcLeftOf(cap),
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: week.usedFraction,
              minHeight: 12,
              backgroundColor: palette.tint,
              color: week.isCapReached ? palette.warning : palette.primary,
              // The amounts go in the label: a progress bar's value must be
              // a number (percent used).
              semanticsLabel:
                  '${l10n.bnpcUsedLabel}: ${l10n.bnpcUsedValue(used, cap)}',
              semanticsValue: '${(week.usedFraction * 100).round()}',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.bnpcUsedIn(week.transactionCount, used),
            style: AppTextStyles.body.copyWith(color: palette.text),
          ),
          if (week.isCapReached) ...[
            const SizedBox(height: 12),
            StatusBanner(tone: BannerTone.warning, title: l10n.bnpcCapReached),
          ],
          const SizedBox(height: 8),
          Text(
            l10n.bnpcResets(ManilaTime.date(week.weekEnd)),
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

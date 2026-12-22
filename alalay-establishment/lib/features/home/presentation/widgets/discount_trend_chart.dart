import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/l10n.dart';
import '../../../transactions/domain/discount_transaction.dart';
import '../../../verify/domain/cardholder.dart';

/// Daily discount totals per card type over the last [days] Manila days.
/// Counts recorded transactions only; no projections.
class DailyDiscountSeries {
  const DailyDiscountSeries(this.days, this.sc, this.pwd);

  /// Manila calendar days (date-only UTC values), oldest first.
  final List<DateTime> days;
  final List<int> sc;
  final List<int> pwd;

  bool get isEmpty => sc.every((v) => v == 0) && pwd.every((v) => v == 0);

  factory DailyDiscountSeries.lastDays(
    List<DiscountTransaction> items, {
    required DateTime now,
    int days = 7,
  }) {
    final today = ManilaTime.day(now);
    final dayList = [
      for (var i = days - 1; i >= 0; i--)
        DateTime.utc(today.year, today.month, today.day - i),
    ];
    final sc = List<int>.filled(days, 0);
    final pwd = List<int>.filled(days, 0);
    for (final t in items) {
      final index = dayList.indexOf(ManilaTime.day(t.createdAt));
      if (index == -1) continue;
      if (t.cardType == CardType.sc) {
        sc[index] += t.discountCentavos;
      } else {
        pwd[index] += t.discountCentavos;
      }
    }
    return DailyDiscountSeries(dayList, sc, pwd);
  }
}

/// Line chart of [DailyDiscountSeries]. Senior Citizen is a solid line and
/// PWD a dashed one, with a legend, so the lines never differ by color
/// alone. Screen readers get the values day by day.
class DiscountTrendChart extends StatelessWidget {
  const DiscountTrendChart({super.key, required this.series});

  final DailyDiscountSeries series;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final scColor = palette.success;
    final pwdColor = palette.warning;
    final maxCentavos = [...series.sc, ...series.pwd].fold<int>(0, math.max);
    final maxY = maxCentavos == 0 ? 100.0 : (maxCentavos / 100) * 1.2;
    final axisStyle = AppTextStyles.caption.copyWith(
      color: palette.textSecondary,
    );

    List<FlSpot> spots(List<int> values) => [
      for (var i = 0; i < values.length; i++)
        FlSpot(i.toDouble(), values[i] / 100),
    ];

    final semantic = [
      for (var i = 0; i < series.days.length; i++)
        l10n.homeChartDay(
          ManilaTime.calendarDate(series.days[i]),
          Money.format(series.sc[i]),
          Money.format(series.pwd[i]),
        ),
    ].join(' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: semantic,
          excludeSemantics: true,
          child: SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (series.days.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: palette.border.withValues(alpha: 0.4),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      interval: maxY / 4,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text('₱${value.round()}', style: axisStyle),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        final i = value.round();
                        if (i < 0 || i >= series.days.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            ManilaTime.weekdayShort(series.days[i]),
                            style: axisStyle,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => palette.text,
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(
                          '${s.barIndex == 0 ? l10n.cardTypeSc : l10n.cardTypePwd} '
                          '${Money.format((s.y * 100).round())}',
                          AppTextStyles.badge.copyWith(color: Colors.white),
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots(series.sc),
                    color: scColor,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                  ),
                  LineChartBarData(
                    spots: spots(series.pwd),
                    color: pwdColor,
                    barWidth: 3,
                    dashArray: const [6, 4],
                    dotData: const FlDotData(show: true),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _LegendItem(label: l10n.cardTypeSc, color: scColor),
              _LegendItem(
                label: l10n.cardTypePwd,
                color: pwdColor,
                dashed: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    this.dashed = false,
  });

  final String label;
  final Color color;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 28,
          height: 3,
          child: dashed
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    3,
                    (_) => Container(width: 6, height: 3, color: color),
                  ),
                )
              : ColoredBox(color: color),
        ),
        const SizedBox(width: 8),
        // Wraps instead of running off a narrow screen with large text.
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(color: context.palette.text),
          ),
        ),
      ],
    );
  }
}

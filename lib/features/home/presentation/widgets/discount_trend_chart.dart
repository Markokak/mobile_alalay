import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/money.dart';
import '../../../transactions/domain/discount_transaction.dart';
import '../../../verify/domain/cardholder.dart';

/// Daily discount totals per card type. Computed from recorded transactions
/// only; no projections.
class DailyDiscountSeries {
  const DailyDiscountSeries(this.days, this.sc, this.pwd);

  final List<DateTime> days;
  final List<int> sc;
  final List<int> pwd;

  bool get isEmpty => sc.every((v) => v == 0) && pwd.every((v) => v == 0);

  factory DailyDiscountSeries.lastDays(
    List<DiscountTransaction> items, {
    int days = 7,
    DateTime? now,
  }) {
    final today = AppDates.startOfDay(now ?? DateTime.now());
    final dayList = [
      for (var i = days - 1; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];
    final sc = List<int>.filled(days, 0);
    final pwd = List<int>.filled(days, 0);
    for (final t in items) {
      final day = AppDates.startOfDay(t.createdAt);
      final index = dayList.indexWhere((d) => d == day);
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

class DiscountTrendChart extends StatelessWidget {
  const DiscountTrendChart({super.key, required this.series});

  final DailyDiscountSeries series;

  @override
  Widget build(BuildContext context) {
    final maxCentavos = [...series.sc, ...series.pwd].fold<int>(0, math.max);
    final maxY = maxCentavos == 0 ? 100.0 : (maxCentavos / 100) * 1.2;

    List<FlSpot> spots(List<int> values) => [
      for (var i = 0; i < values.length; i++)
        FlSpot(i.toDouble(), values[i] / 100),
    ];

    final semantic = StringBuffer('Discounts per day, last 7 days. ');
    for (var i = 0; i < series.days.length; i++) {
      semantic.write(
        '${AppDates.weekday(series.days[i])}: '
        'SC ${Money.format(series.sc[i])}, PWD ${Money.format(series.pwd[i])}. ',
      );
    }

    return Semantics(
      label: semantic.toString(),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 190,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (series.days.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: maxY / 4,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          '₱${value.round()}',
                          style: AppTextStyles.badge.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.round();
                        if (i < 0 || i >= series.days.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            AppDates.weekday(series.days[i]),
                            style: AppTextStyles.badge.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.text,
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(
                          '${s.barIndex == 0 ? 'SC' : 'PWD'} '
                          '${Money.format((s.y * 100).round())}',
                          AppTextStyles.badge.copyWith(color: Colors.white),
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots(series.sc),
                    color: AppColors.scForeground,
                    barWidth: 3,
                    isCurved: false,
                    dotData: const FlDotData(show: true),
                  ),
                  LineChartBarData(
                    spots: spots(series.pwd),
                    color: AppColors.pwdForeground,
                    barWidth: 3,
                    isCurved: false,
                    dashArray: const [6, 4],
                    dotData: const FlDotData(show: true),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _LegendItem(
                label: 'Senior Citizen',
                color: AppColors.scForeground,
              ),
              _LegendItem(
                label: 'PWD',
                color: AppColors.pwdForeground,
                dashed: true,
              ),
            ],
          ),
        ],
      ),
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
              : Container(color: color),
        ),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.body),
      ],
    );
  }
}

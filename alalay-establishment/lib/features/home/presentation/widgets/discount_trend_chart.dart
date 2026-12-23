import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/text_width.dart';
import '../../../../l10n/l10n.dart';
import '../../../transactions/domain/discount_transaction.dart';
import '../../../verify/domain/cardholder.dart';

/// Daily discount totals per card type over the last [days] Manila days.
/// Counts recorded transactions only; no projections. Receipts whose
/// discount is not known yet are left out.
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
      final discount = t.discountCentavos;
      if (index == -1 || discount == null) continue;
      if (t.cardType == CardType.sc) {
        sc[index] += discount;
      } else {
        pwd[index] += discount;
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

  /// Lines between the bottom and the top of the chart.
  static const int _steps = 4;

  /// Space between an axis label and the chart.
  static const double _labelSpace = 8;

  /// The size of the axis labels: with the page's text size, but only as far
  /// as all the days fit next to each other. Returns the room that the
  /// labels need on each side.
  static ({double textScale, double left, double right, double bottom}) _axis(
    BuildContext context, {
    required double width,
    required TextStyle style,
    required Iterable<String> amounts,
    required Iterable<String> days,
  }) {
    const gap = 4.0;
    double widest(Iterable<String> labels) => [
      for (final label in labels)
        textWidth(context, label, style, scaler: TextScaler.noScaling),
    ].reduce(math.max);

    final size = style.fontSize!;
    final amount = widest(amounts);
    final day = widest(days);
    // Every day label is centered on its point, so half of the last one
    // stands out on the right.
    final fits =
        (width - _labelSpace - gap * (days.length - 1)) /
        (amount + day * (days.length - 0.5));
    final textScale = [
      MediaQuery.textScalerOf(context).scale(size) / size,
      AppConfig.maxChartLabelTextScale,
      fits,
    ].reduce(math.min);
    return (
      textScale: textScale,
      left: amount * textScale + _labelSpace,
      right: day * textScale / 2,
      bottom: size * style.height! * textScale + _labelSpace + gap,
    );
  }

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

    String amountLabel(double pesos) => '₱${pesos.round()}';
    final dayLabels = series.days.map(ManilaTime.weekdayShort).toList();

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final axis = _axis(
                  context,
                  width: constraints.maxWidth,
                  style: axisStyle,
                  amounts: [
                    for (var i = 0; i <= _steps; i++)
                      amountLabel(maxY * i / _steps),
                  ],
                  days: dayLabels,
                );
                Widget label(String text, TitleMeta meta) => SideTitleWidget(
                  meta: meta,
                  space: _labelSpace,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: axisStyle,
                    textScaler: TextScaler.linear(axis.textScale),
                  ),
                );

                return Padding(
                  padding: EdgeInsets.only(right: axis.right),
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: (series.days.length - 1).toDouble(),
                      minY: 0,
                      maxY: maxY,
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: maxY / _steps,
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
                            reservedSize: axis.left,
                            interval: maxY / _steps,
                            getTitlesWidget: (value, meta) =>
                                label(amountLabel(value), meta),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: axis.bottom,
                            getTitlesWidget: (value, meta) {
                              final i = value.round();
                              return i < 0 || i >= dayLabels.length
                                  ? const SizedBox.shrink()
                                  : label(dayLabels[i], meta);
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
                                AppTextStyles.badge.copyWith(
                                  color: Colors.white,
                                ),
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
                );
              },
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

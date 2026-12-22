import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// True when text is scaled so far that side-by-side rows no longer fit a
/// narrow phone; rows then stack their label above the value.
bool useStackedRows(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 16 * 1.45;

/// Label on the left, value on the right, as in the design's detail cards.
/// Stacks at large text. [semanticValue] is what a screen reader says for
/// the value when it differs (a masked number).
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.labelStyle,
    this.valueStyle,
    this.semanticValue,
    this.padding = const EdgeInsets.symmetric(vertical: 6),
  }) : assert(value != null || valueWidget != null);

  final String label;
  final String? value;
  final Widget? valueWidget;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final String? semanticValue;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resolvedLabelStyle =
        labelStyle ?? AppTextStyles.body.copyWith(color: palette.textSecondary);
    final labelText = Text(label, style: resolvedLabelStyle);
    final style =
        valueStyle ?? AppTextStyles.value.copyWith(color: palette.text);

    Widget stacked() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        labelText,
        const SizedBox(height: 2),
        valueWidget ?? Text(value!, style: style),
      ],
    );

    final row = Padding(
      padding: padding,
      child: useStackedRows(context)
          ? stacked()
          : LayoutBuilder(
              builder: (context, constraints) {
                // The value takes the width it needs, up to two thirds of
                // the row, and the label gets the rest. A word of the label
                // is never split: when the longest one does not fit beside
                // the value, the label goes above the value instead.
                const gap = 12.0;
                final available = constraints.maxWidth - gap;
                final valueMax = math.min(
                  available * 2 / 3,
                  available - _longestWordWidth(context, resolvedLabelStyle),
                );
                if (valueMax < available / 3) return stacked();
                return Row(
                  children: [
                    Expanded(child: labelText),
                    const SizedBox(width: gap),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: valueMax),
                      child:
                          valueWidget ??
                          Text(value!, textAlign: TextAlign.end, style: style),
                    ),
                  ],
                );
              },
            ),
    );
    if (semanticValue == null) return row;
    return Semantics(
      label: '$label: $semanticValue',
      excludeSemantics: true,
      child: row,
    );
  }

  double _longestWordWidth(BuildContext context, TextStyle style) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // As the label's Text draws it: merged with the inherited style, which
    // brings the theme's letter spacing.
    final effective = DefaultTextStyle.of(context).style.merge(style);
    var longest = 0.0;
    for (final word in label.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: effective),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      longest = math.max(longest, painter.width.ceilToDouble() + 1);
      painter.dispose();
    }
    return longest;
  }
}

/// Label above a bold value.
class LabeledValue extends StatelessWidget {
  const LabeledValue({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.semanticValue,
    this.valueStyle,
  }) : assert(value != null || valueWidget != null);

  final String label;
  final String? value;
  final Widget? valueWidget;

  /// What a screen reader says for the value, when it differs from [value]
  /// (a masked number, for example).
  final String? semanticValue;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 4),
        valueWidget ??
            Text(
              value!,
              style:
                  valueStyle ??
                  AppTextStyles.subtitle.copyWith(color: palette.text),
            ),
      ],
    );
    if (semanticValue == null) return content;
    return Semantics(
      label: '$label: $semanticValue',
      excludeSemantics: true,
      child: content,
    );
  }
}

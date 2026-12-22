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
    final labelText = Text(
      label,
      style:
          labelStyle ??
          AppTextStyles.body.copyWith(color: palette.textSecondary),
    );
    final style =
        valueStyle ?? AppTextStyles.value.copyWith(color: palette.text);

    final Widget row;
    if (useStackedRows(context)) {
      row = Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            labelText,
            const SizedBox(height: 2),
            valueWidget ?? Text(value!, style: style),
          ],
        ),
      );
    } else {
      row = Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: labelText),
            const SizedBox(width: 12),
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child:
                    valueWidget ??
                    Text(value!, textAlign: TextAlign.end, style: style),
              ),
            ),
          ],
        ),
      );
    }
    if (semanticValue == null) return row;
    return Semantics(
      label: '$label: $semanticValue',
      excludeSemantics: true,
      child: row,
    );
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

import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

/// Label on the left, value (text or widget) on the right. Wraps under the
/// label when text scaling leaves no room.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.valueStyle,
  }) : assert(value != null || valueWidget != null);

  final String label;
  final String? value;
  final Widget? valueWidget;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final valueChild =
        valueWidget ??
        Text(
          value!,
          textAlign: TextAlign.right,
          style: valueStyle ?? AppTextStyles.bodyStrong,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(label, style: AppTextStyles.muted),
          valueChild,
        ],
      ),
    );
  }
}

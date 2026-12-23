import 'package:flutter/material.dart';

import 'key_value_row.dart';

/// An icon with text beside it, and an optional [trailing] chevron. At large
/// text the icon goes above the text, so the text gets the whole width and
/// long words stay in one piece.
class IconTextRow extends StatelessWidget {
  const IconTextRow({
    super.key,
    required this.icon,
    required this.child,
    this.trailing,
    this.gap = 14,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final Widget icon;
  final Widget child;
  final Widget? trailing;
  final double gap;

  /// Side by side only: top (default) or centered.
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    if (useStackedRows(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [icon, const Spacer(), ?trailing]),
          const SizedBox(height: 8),
          child,
        ],
      );
    }
    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        icon,
        SizedBox(width: gap),
        Expanded(child: child),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

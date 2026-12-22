import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label);

  final T value;
  final String label;
}

/// One-of-several choice drawn as joined segments (the Verify tabs, the
/// Transactions tabs, Display language). The selected segment is filled with
/// the primary color. When a label would not fit side by side, the segments
/// stack instead, so no label is ever cut off.
class ChoiceSegments<T> extends StatelessWidget {
  const ChoiceSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<ChoiceOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  static const double _outer = 4;
  static const double _gap = 4;
  static const double _hPad = 8;

  bool _fitsInRow(BuildContext context, double maxWidth) {
    final n = options.length;
    final segment = (maxWidth - 2 * _outer - (n - 1) * _gap) / n - 2 * _hPad;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // As the segment's Text draws it, with the inherited letter spacing.
    final style = DefaultTextStyle.of(context).style
        .merge(AppTextStyles.segment);
    for (final option in options) {
      final painter = TextPainter(
        text: TextSpan(text: option.label, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      if (width > segment) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inRow = _fitsInRow(context, constraints.maxWidth);
        final segments = [
          for (final option in options)
            _Segment(
              label: option.label,
              selected: option.value == selected,
              onTap: () => onChanged(option.value),
            ),
        ];
        return Container(
          padding: const EdgeInsets.all(_outer),
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(AppDimens.radiusCard),
            border: Border.fromBorderSide(palette.borderSide),
          ),
          child: inRow
              ? Row(
                  children: [
                    for (var i = 0; i < segments.length; i++) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      Expanded(child: segments[i]),
                    ],
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < segments.length; i++) ...[
                      if (i > 0) const SizedBox(height: _gap),
                      segments[i],
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ChoiceSegments._hPad,
                  vertical: 10,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.segment.copyWith(
                    color: selected ? palette.onPrimary : palette.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

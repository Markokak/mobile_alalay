import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import 'whole_word_text.dart';

/// White card with a thin border and 10 dp corners, optionally with a
/// section heading. Every card in the app uses it, so they line up.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.heading,
    this.color,
    this.padding = const EdgeInsets.all(AppDimens.cardPadding),
  });

  final Widget child;
  final String? heading;

  /// Background; the palette's card color when null.
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (heading != null) ...[
              SectionTitle(heading!),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Blue section heading, read as a heading by screen readers.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: WholeWordText(
        text,
        style: AppTextStyles.title.copyWith(color: context.palette.primary),
      ),
    );
  }
}

/// Upper-case grey label above a group (CASHIER ACCOUNT, TODAY'S
/// TRANSACTIONS), read as a heading.
class OverlineLabel extends StatelessWidget {
  const OverlineLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.overline.copyWith(
          color: color ?? context.palette.textSecondary,
        ),
      ),
    );
  }
}

/// Thin divider in the border color, with space around it.
class CardDivider extends StatelessWidget {
  const CardDivider({super.key, this.space = 16});

  final double space;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: space / 2),
      child: Divider(
        height: palette.borderWidth,
        thickness: palette.borderWidth,
        color: palette.border.withValues(alpha: 0.4),
      ),
    );
  }
}

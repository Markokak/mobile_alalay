import 'package:flutter/material.dart';

import '../../features/profile/domain/card_type.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/card_type_style.dart';

/// Small rounded label.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.semanticLabel,
  });

  final String label;
  final Color background;
  final Color foreground;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
          border: Border.all(color: foreground),
        ),
        child: Text(
          label,
          style: AppTextStyles.badge.copyWith(color: foreground),
        ),
      ),
    );
  }
}

class CardTypeBadge extends StatelessWidget {
  const CardTypeBadge({super.key, required this.cardType, this.long = false});

  final CardType cardType;

  /// `Senior Citizen` instead of `SC`.
  final bool long;

  @override
  Widget build(BuildContext context) {
    final style = CardTypeStyle.of(cardType);
    return AppBadge(
      label: long ? cardType.label : cardType.shortLabel,
      semanticLabel: '${cardType.label} card',
      background: style.background,
      foreground: style.foreground,
    );
  }
}

import 'package:flutter/material.dart';

import '../../features/verify/domain/cardholder.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Small rounded label. Used for card types and receipt status.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.semanticLabel,
  });

  factory AppBadge.needsReview() => const AppBadge(
    label: 'Needs review',
    background: AppColors.warningBackground,
    foreground: AppColors.warningForeground,
  );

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
  const CardTypeBadge({super.key, required this.cardType});

  final CardType cardType;

  @override
  Widget build(BuildContext context) {
    return switch (cardType) {
      CardType.sc => const AppBadge(
        label: 'SC',
        semanticLabel: 'Senior Citizen card',
        background: AppColors.scBackground,
        foreground: AppColors.scForeground,
      ),
      CardType.pwd => const AppBadge(
        label: 'PWD',
        semanticLabel: 'PWD card',
        background: AppColors.pwdBackground,
        foreground: AppColors.pwdForeground,
      ),
    };
  }
}

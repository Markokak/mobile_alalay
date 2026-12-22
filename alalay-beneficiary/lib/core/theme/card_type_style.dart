import 'package:flutter/material.dart';

import '../../features/profile/domain/card_type.dart';
import 'app_colors.dart';

/// Accent colours per card type, used by the digital ID, badges and progress
/// bars. Same badge colours as the Establishment App.
class CardTypeStyle {
  const CardTypeStyle({
    required this.foreground,
    required this.background,
    required this.gradient,
  });

  final Color foreground;
  final Color background;
  final LinearGradient gradient;

  static CardTypeStyle of(CardType type) => switch (type) {
    CardType.sc => const CardTypeStyle(
      foreground: AppColors.scForeground,
      background: AppColors.scBackground,
      gradient: LinearGradient(
        colors: [Color(0xFF1F5F3A), Color(0xFF3FA06A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    CardType.pwd => const CardTypeStyle(
      foreground: AppColors.pwdForeground,
      background: AppColors.pwdBackground,
      gradient: LinearGradient(
        colors: [Color(0xFF7C2D12), Color(0xFFC2410C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
  };
}

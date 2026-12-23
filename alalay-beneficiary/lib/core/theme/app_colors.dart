import 'package:flutter/material.dart';

/// Brand colors, measured from the design (design/screens/beneficiary).
///
/// Screens do not use these directly. They read `context.palette`
/// ([AppPalette]), which swaps in stronger colors when high contrast is on.
abstract final class AppColors {
  static const Color primary = Color(0xFF0038A8);
  static const Color background = Color(0xFFF4F7FC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color tint = Color(0xFFE8EEFB);
  static const Color text = Color(0xFF0E1A33);
  static const Color textSecondary = Color(0xFF3F4E6A);

  /// For borders only: too light for text.
  static const Color border = Color(0xFF6F7F9E);

  static const Color success = Color(0xFF17753A);
  static const Color successBackground = Color(0xFFE4F4EA);
  static const Color error = Color(0xFFC41230);
  static const Color errorBackground = Color(0xFFFDE9ED);
  static const Color warning = Color(0xFF8F5400);
  static const Color warningBackground = Color(0xFFFFF3CF);

  /// Camera area of the QR scanner, as in the Establishment App.
  static const Color scanner = Color(0xFF0E1A33);

  /// Corner marks and scan line on [scanner].
  static const Color scannerAccent = Color(0xFFFCD116);

  /// Header gradient, top left to bottom right.
  static const List<Color> gradient = [
    Color(0xFF0D1C3C),
    Color(0xFF0038A8),
    Color(0xFF1F63C6),
  ];
}

/// Spacing, size and radius tokens.
abstract final class AppDimens {
  static const double pagePadding = 20;
  static const double cardPadding = 18;
  static const double sectionGap = 16;

  /// Space between a dialog and the sides of the phone.
  static const double dialogMargin = 24;
  static const double radiusCard = 10;
  static const double radiusButton = 10;
  static const double radiusInput = 10;
  static const double radiusBadge = 8;

  /// Large buttons for older users.
  static const double buttonHeight = 56;
  static const double minTapTarget = 48;
}

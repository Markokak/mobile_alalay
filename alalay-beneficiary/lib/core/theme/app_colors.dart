import 'package:flutter/material.dart';

/// Design tokens from the ALALAY Figma file.
abstract final class AppColors {
  static const Color primary = Color(0xFF0F766E);
  static const Color gradientStart = Color(0xFF236D61);
  static const Color gradientEnd = Color(0xFF3DC1AC);
  static const Color surfaceTint = Color(0xFFF0FDFA);
  static const Color scannerBackground = Color(0xFF042F2E);
  static const Color scannerAccent = Color(0xFF2DD4BF);

  static const Color text = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF4B5563);
  static const Color border = Color(0xFFE5E7EB);
  static const Color background = Color(0xFFFFFFFF);

  static const Color scBackground = Color(0xFFDCFCE7);
  static const Color scForeground = Color(0xFF2E7849);
  static const Color pwdBackground = Color(0xFFFEF3C7);
  static const Color pwdForeground = Color(0xFF92400E);

  static const Color errorBackground = Color(0xFFFEE2E2);
  static const Color errorForeground = Color(0xFFB91C1C);
  static const Color warningBackground = Color(0xFFFEF3C7);
  static const Color warningForeground = Color(0xFF92400E);
  static const Color successBackground = Color(0xFFDCFCE7);
  static const Color successForeground = Color(0xFF2E7849);

  static const Color inactiveIcon = Color(0xFF9CA3AF);

  static const LinearGradient headerGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Spacing and radius tokens.
abstract final class AppDimens {
  static const double pagePadding = 20;
  static const double radiusCard = 12;
  static const double radiusButton = 10;
  static const double radiusInput = 10;
  static const double radiusBadge = 6;
  static const double buttonHeight = 52;
  static const double minTapTarget = 48;
  static const double headerHeight = 62;
}

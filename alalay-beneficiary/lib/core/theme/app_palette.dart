import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The colors of the current theme, by role. Read it with `context.palette`.
///
/// [standard] is the design. [highContrast] (Settings) uses near-black text,
/// dark 2 px borders and darker status colors, 7:1 or better on their
/// backgrounds.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.background,
    required this.card,
    required this.tint,
    required this.text,
    required this.textSecondary,
    required this.border,
    required this.borderWidth,
    required this.success,
    required this.successBackground,
    required this.error,
    required this.errorBackground,
    required this.warning,
    required this.warningBackground,
    required this.scanner,
    required this.scannerAccent,
    required this.gradient,
    required this.isHighContrast,
  });

  final Color primary;
  final Color onPrimary;
  final Color background;
  final Color card;
  final Color tint;
  final Color text;
  final Color textSecondary;
  final Color border;
  final double borderWidth;
  final Color success;
  final Color successBackground;
  final Color error;
  final Color errorBackground;
  final Color warning;
  final Color warningBackground;
  final Color scanner;
  final Color scannerAccent;
  final List<Color> gradient;
  final bool isHighContrast;

  static const standard = AppPalette(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    background: AppColors.background,
    card: AppColors.card,
    tint: AppColors.tint,
    text: AppColors.text,
    textSecondary: AppColors.textSecondary,
    border: AppColors.border,
    borderWidth: 1,
    success: AppColors.success,
    successBackground: AppColors.successBackground,
    error: AppColors.error,
    errorBackground: AppColors.errorBackground,
    warning: AppColors.warning,
    warningBackground: AppColors.warningBackground,
    scanner: AppColors.scanner,
    scannerAccent: AppColors.scannerAccent,
    gradient: AppColors.gradient,
    isHighContrast: false,
  );

  static const highContrast = AppPalette(
    primary: Color(0xFF002C86),
    onPrimary: Colors.white,
    background: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    tint: AppColors.tint,
    text: Color(0xFF000000),
    textSecondary: AppColors.text,
    border: AppColors.text,
    borderWidth: 2,
    success: Color(0xFF0B5527),
    successBackground: AppColors.successBackground,
    error: Color(0xFF8E0A22),
    errorBackground: AppColors.errorBackground,
    warning: Color(0xFF5E3700),
    warningBackground: AppColors.warningBackground,
    scanner: AppColors.scanner,
    scannerAccent: AppColors.scannerAccent,
    gradient: [Color(0xFF0D1C3C), Color(0xFF002C86)],
    isHighContrast: true,
  );

  LinearGradient get headerGradient => LinearGradient(
    colors: gradient,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  BorderSide get borderSide => BorderSide(color: border, width: borderWidth);

  @override
  AppPalette copyWith({Color? primary, Color? text, bool? isHighContrast}) =>
      AppPalette(
        primary: primary ?? this.primary,
        onPrimary: onPrimary,
        background: background,
        card: card,
        tint: tint,
        text: text ?? this.text,
        textSecondary: textSecondary,
        border: border,
        borderWidth: borderWidth,
        success: success,
        successBackground: successBackground,
        error: error,
        errorBackground: errorBackground,
        warning: warning,
        warningBackground: warningBackground,
        scanner: scanner,
        scannerAccent: scannerAccent,
        gradient: gradient,
        isHighContrast: isHighContrast ?? this.isHighContrast,
      );

  /// Switching contrast swaps the palette at once; colors are not blended.
  @override
  AppPalette lerp(covariant AppPalette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.standard;
}

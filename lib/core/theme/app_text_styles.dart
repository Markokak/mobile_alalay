import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Montserrat type scale. Body text never goes below 14sp.
abstract final class AppTextStyles {
  static TextStyle get _base => GoogleFonts.montserrat(color: AppColors.text);

  static TextStyle get display =>
      _base.copyWith(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2);
  static TextStyle get title =>
      _base.copyWith(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25);
  static TextStyle get subtitle =>
      _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3);
  static TextStyle get body =>
      _base.copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.45);
  static TextStyle get bodyStrong =>
      _base.copyWith(fontSize: 14, fontWeight: FontWeight.w600, height: 1.45);
  static TextStyle get muted => _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textMuted,
  );
  static TextStyle get label => _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: AppColors.textMuted,
  );
  static TextStyle get statValue =>
      _base.copyWith(fontSize: 24, fontWeight: FontWeight.w700, height: 1.2);
  static TextStyle get button =>
      _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  static TextStyle get badge =>
      _base.copyWith(fontSize: 12, fontWeight: FontWeight.w700);
}

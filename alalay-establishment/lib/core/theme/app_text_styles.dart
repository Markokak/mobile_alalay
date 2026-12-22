import 'package:flutter/painting.dart';

/// Type scale from the design, before text scaling: Lexend for headings,
/// buttons and important values, Atkinson Hyperlegible for normal text.
/// No text is smaller than 14.
///
/// Atkinson Hyperlegible has no peso sign, so its styles fall back to Lexend
/// for it. The styles carry no color: text takes the theme's text color
/// unless a screen sets one from `context.palette`.
abstract final class AppTextStyles {
  static const String headingFont = 'Lexend';
  static const String bodyFont = 'Atkinson Hyperlegible';
  static const List<String> _bodyFallback = [headingFont];

  static const TextStyle display = TextStyle(
    fontFamily: headingFont,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const TextStyle headline = TextStyle(
    fontFamily: headingFont,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );
  static const TextStyle title = TextStyle(
    fontFamily: headingFont,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const TextStyle subtitle = TextStyle(
    fontFamily: headingFont,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const TextStyle body = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _bodyFallback,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _bodyFallback,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.45,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _bodyFallback,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// Values in detail rows (names, amounts, dates).
  static const TextStyle value = TextStyle(
    fontFamily: headingFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  /// Upper-case labels on the Home cards and Settings sections.
  static const TextStyle overline = TextStyle(
    fontFamily: headingFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: 0.6,
  );
  static const TextStyle label = TextStyle(
    fontFamily: headingFont,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );
  static const TextStyle statValue = TextStyle(
    fontFamily: headingFont,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    height: 1.1,
  );
  static const TextStyle amountLarge = TextStyle(
    fontFamily: headingFont,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );
  static const TextStyle amount = TextStyle(
    fontFamily: headingFont,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );
  static const TextStyle button = TextStyle(
    fontFamily: headingFont,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  /// Tab labels (the Verify and Transactions tabs): one size below [button]
  /// and without the theme's letter spacing, so "Enter ID number" fits
  /// beside "Scan ID" on a 360 dp phone.
  static const TextStyle segment = TextStyle(
    fontFamily: headingFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0,
  );
  static const TextStyle badge = TextStyle(
    fontFamily: headingFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

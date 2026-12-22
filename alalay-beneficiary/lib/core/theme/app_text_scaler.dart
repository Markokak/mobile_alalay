import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The phone's own text size times the app's text size setting, capped at
/// [maxScaleFactor] so every screen still fits a 360 dp wide phone.
///
/// Keeps the phone's scaler, so Android's nonlinear large-text scaling still
/// applies.
final class AppTextScaler extends TextScaler {
  const AppTextScaler({
    required this.system,
    required this.factor,
    required this.maxScaleFactor,
  });

  final TextScaler system;
  final double factor;
  final double maxScaleFactor;

  @override
  double scale(double fontSize) =>
      math.min(system.scale(fontSize) * factor, fontSize * maxScaleFactor);

  @override
  @Deprecated('Use scale instead.')
  double get textScaleFactor =>
      // ignore: deprecated_member_use
      math.min(system.textScaleFactor * factor, maxScaleFactor);

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler &&
      other.system == system &&
      other.factor == factor &&
      other.maxScaleFactor == maxScaleFactor;

  @override
  int get hashCode => Object.hash(system, factor, maxScaleFactor);

  @override
  String toString() => 'AppTextScaler($system x $factor, max $maxScaleFactor)';
}

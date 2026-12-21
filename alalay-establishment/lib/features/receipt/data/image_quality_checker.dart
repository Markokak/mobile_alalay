import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../../core/config/app_config.dart';

enum ImageQualityIssue { unreadable, tooSmall, tooDark, tooBright }

class ImageQualityReport {
  const ImageQualityReport.ok() : issue = null;
  const ImageQualityReport.failed(ImageQualityIssue this.issue);

  final ImageQualityIssue? issue;
  bool get ok => issue == null;
}

/// Rejects photos that are too small, too dark, too bright, or hold too
/// little text to be a complete receipt.
class ImageQualityChecker {
  const ImageQualityChecker();

  /// Decodes in a background isolate so the UI stays responsive.
  Future<ImageQualityReport> checkImage(String path) =>
      compute(analyzeImageFile, path);

  bool hasEnoughText(int lineCount) =>
      lineCount >= AppConfig.minReceiptTextLines;
}

/// Top-level so it can run in an isolate.
ImageQualityReport analyzeImageFile(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return const ImageQualityReport.failed(ImageQualityIssue.unreadable);
  }
  final decoded = img.decodeImage(file.readAsBytesSync());
  if (decoded == null) {
    return const ImageQualityReport.failed(ImageQualityIssue.unreadable);
  }
  return analyzeImage(decoded);
}

ImageQualityReport analyzeImage(img.Image image) {
  final shortSide = math.min(image.width, image.height);
  if (shortSide < AppConfig.minReceiptImageShortSide) {
    return const ImageQualityReport.failed(ImageQualityIssue.tooSmall);
  }

  final sample = img.copyResize(image, width: 160);
  var sum = 0.0;
  var count = 0;
  for (final pixel in sample) {
    sum += pixel.luminanceNormalized;
    count++;
  }
  final mean = count == 0 ? 0.0 : sum / count;
  if (mean < AppConfig.minReceiptBrightness) {
    return const ImageQualityReport.failed(ImageQualityIssue.tooDark);
  }
  if (mean > AppConfig.maxReceiptBrightness) {
    return const ImageQualityReport.failed(ImageQualityIssue.tooBright);
  }
  return const ImageQualityReport.ok();
}

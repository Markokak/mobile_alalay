import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/ocr_result.dart';
import 'image_quality_checker.dart';
import 'item_category_resolver.dart';
import 'receipt_patterns.dart';

const String kReceiptRetakeMessage =
    'The receipt is not clear or complete. Retake the photo.';

sealed class ReceiptOcrOutcome {
  const ReceiptOcrOutcome();
}

final class OcrSuccess extends ReceiptOcrOutcome {
  const OcrSuccess(this.result);
  final OcrResult result;
}

final class OcrNeedsRetake extends ReceiptOcrOutcome {
  const OcrNeedsRetake([this.message = kReceiptRetakeMessage]);
  final String message;
}

/// Reads a receipt photo on the device with ML Kit (Latin script). No image
/// or text leaves the device here.
class ReceiptOcrService {
  ReceiptOcrService(this._quality, this._categoryResolver);

  final ImageQualityChecker _quality;
  final ItemCategoryResolver _categoryResolver;

  Future<ReceiptOcrOutcome> process(
    String imagePath,
    Establishment establishment,
  ) async {
    final quality = await _quality.checkImage(imagePath);
    if (!quality.ok) return const OcrNeedsRetake();

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final RecognizedText recognized;
    try {
      recognized = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
    } on PlatformException {
      return const OcrNeedsRetake();
    } finally {
      await recognizer.close();
    }

    final lines = [
      for (final block in recognized.blocks)
        for (final line in block.lines)
          OcrLine(
            text: line.text,
            left: line.boundingBox.left,
            top: line.boundingBox.top,
            right: line.boundingBox.right,
            bottom: line.boundingBox.bottom,
          ),
    ];
    if (!_quality.hasEnoughText(lines.length)) return const OcrNeedsRetake();

    final rows = ReceiptTextParser.groupIntoRows(lines);
    final parsed = ReceiptTextParser.parse(
      rows,
      captureReceiptNumber: AppConfig.enableDuplicateReceiptCheck,
    );
    final total = parsed.totalCentavos;
    final discount = parsed.discountCentavos;
    if (total == null || discount == null || discount > total) {
      return const OcrNeedsRetake();
    }

    return OcrSuccess(
      OcrResult(
        totalCentavos: total,
        discountCentavos: discount,
        categories: _categoryResolver.resolve(establishment, rows),
        has5: parsed.has5,
        has20: parsed.has20,
        confidence: parsed.confidence,
        receiptNumber: parsed.receiptNumber,
        fivePercentDiscountCentavos: parsed.fivePercentCentavos,
        twentyPercentLineCount: parsed.twentyPercentLineCount,
      ),
    );
  }
}

final receiptOcrServiceProvider = Provider<ReceiptOcrService>(
  (ref) => ReceiptOcrService(
    const ImageQualityChecker(),
    ref.watch(itemCategoryResolverProvider),
  ),
);

/// One recognised text line with its position on the image.
class OcrLine {
  const OcrLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => (bottom - top).abs();
}

class ParsedReceipt {
  const ParsedReceipt({
    this.totalCentavos,
    this.discountCentavos,
    this.has5 = false,
    this.has20 = false,
    this.fivePercentCentavos = 0,
    this.twentyPercentLineCount = 0,
    this.receiptNumber,
    this.confidence = 0,
  });

  final int? totalCentavos;
  final int? discountCentavos;
  final bool has5;
  final bool has20;
  final int fivePercentCentavos;
  final int twentyPercentLineCount;
  final String? receiptNumber;
  final double confidence;
}

/// Pure text logic, unit tested without ML Kit.
abstract final class ReceiptTextParser {
  /// ML Kit returns columns as separate lines. Rebuild printed rows by
  /// grouping lines whose vertical centres line up, left to right.
  static List<String> groupIntoRows(List<OcrLine> lines) {
    if (lines.isEmpty) return const [];
    final sorted = [...lines]..sort((a, b) => a.centerY.compareTo(b.centerY));

    final rows = <List<OcrLine>>[];
    for (final line in sorted) {
      if (rows.isNotEmpty) {
        final row = rows.last;
        final rowCenter =
            row.map((l) => l.centerY).reduce((a, b) => a + b) / row.length;
        final rowHeight =
            row.map((l) => l.height).reduce((a, b) => a + b) / row.length;
        final tolerance =
            0.6 * (line.height < rowHeight ? line.height : rowHeight);
        if ((line.centerY - rowCenter).abs() <= tolerance) {
          row.add(line);
          continue;
        }
      }
      rows.add([line]);
    }

    return [
      for (final row in rows)
        (row..sort((a, b) => a.left.compareTo(b.left)))
            .map((l) => l.text.trim())
            .where((t) => t.isNotEmpty)
            .join('  '),
    ].where((r) => r.isNotEmpty).toList(growable: false);
  }

  /// Last money amount on [row], in centavos.
  static int? lastAmount(String row) {
    final matches = ReceiptPatterns.amount.allMatches(row).toList();
    if (matches.isEmpty) return null;
    final m = matches.last;
    final whole = int.parse(m.group(1)!.replaceAll(',', ''));
    final fraction = int.parse(m.group(2)!);
    return whole * 100 + fraction;
  }

  static bool _hasWords(String row) => RegExp(r'[A-Za-z]{3,}').hasMatch(row);

  static ParsedReceipt parse(
    List<String> rows, {
    bool captureReceiptNumber = false,
  }) {
    int? total;
    var totalPriority = ReceiptPatterns.totalKeywords.length;

    final twentyAmounts = <int>[];
    var fiveSum = 0;
    var fiveFound = false;
    final genericAmounts = <int>[];
    String? receiptNumber;

    int? amountOnOrAfter(int i) {
      final own = lastAmount(rows[i]);
      if (own != null) return own;
      // Label and amount printed on separate lines.
      if (i + 1 < rows.length && !_hasWords(rows[i + 1])) {
        return lastAmount(rows[i + 1]);
      }
      return null;
    }

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];

      if (captureReceiptNumber && receiptNumber == null) {
        receiptNumber = ReceiptPatterns.receiptNumber
            .firstMatch(row)
            ?.group(1)
            ?.toUpperCase();
      }

      // Total: the strongest keyword wins; on a tie the later line wins
      // (the amount due is printed after the subtotal and discounts).
      if (!ReceiptPatterns.totalExclusions.hasMatch(row)) {
        for (var p = 0; p < ReceiptPatterns.totalKeywords.length; p++) {
          if (!ReceiptPatterns.totalKeywords[p].hasMatch(row)) continue;
          if (p <= totalPriority) {
            final amount = amountOnOrAfter(i);
            if (amount != null) {
              total = amount;
              totalPriority = p;
            }
          }
          break;
        }
      }

      // Discounts.
      if (ReceiptPatterns.discountLine.hasMatch(row) &&
          !ReceiptPatterns.discountExclusions.hasMatch(row) &&
          !ReceiptPatterns.totalKeywords.any((k) => k.hasMatch(row))) {
        final amount = amountOnOrAfter(i);
        if (amount == null || amount == 0) continue;
        if (ReceiptPatterns.fivePercent.hasMatch(row)) {
          fiveFound = true;
          fiveSum += amount;
        } else if (ReceiptPatterns.twentyPercent.hasMatch(row)) {
          twentyAmounts.add(amount);
        } else {
          genericAmounts.add(amount);
        }
      }
    }

    // A plain "DISCOUNT" line counts as the 20% discount only when the
    // receipt shows no SC / PWD / 5% line at all.
    if (twentyAmounts.isEmpty && !fiveFound && genericAmounts.isNotEmpty) {
      twentyAmounts.addAll(genericAmounts);
    }

    // The same 20% amount printed twice (detail line and summary) is one
    // discount.
    final distinctTwenty = twentyAmounts.toSet();
    final twentySum = distinctTwenty.fold<int>(0, (a, b) => a + b);
    final has20 = distinctTwenty.isNotEmpty;
    final discount = has20 || fiveFound ? twentySum + fiveSum : null;

    var confidence = 0.0;
    if (total != null) confidence += 0.45;
    if (discount != null) confidence += 0.45;
    if (total != null && discount != null && discount < total) {
      confidence += 0.10;
    }

    return ParsedReceipt(
      totalCentavos: total,
      discountCentavos: discount,
      has5: fiveFound,
      has20: has20,
      fivePercentCentavos: fiveSum,
      twentyPercentLineCount: distinctTwenty.length,
      receiptNumber: receiptNumber,
      confidence: double.parse(confidence.toStringAsFixed(2)),
    );
  }
}

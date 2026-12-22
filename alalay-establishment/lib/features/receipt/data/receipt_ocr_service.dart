import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/ocr_result.dart';
import 'image_quality_checker.dart';
import 'item_category_resolver.dart';
import 'receipt_patterns.dart';

/// Why a receipt photo could not be read. The screen picks its advice from
/// it.
enum UnclearReason {
  tooDark,
  tooBright,
  tooSmall,
  unreadable,
  notEnoughText,
  valuesMissing,
  discountAboveTotal,
}

sealed class ReceiptOcrOutcome {
  const ReceiptOcrOutcome();
}

final class OcrSuccess extends ReceiptOcrOutcome {
  const OcrSuccess(this.result);
  final OcrResult result;
}

/// The photo is not clear or complete enough. Amounts read from it are not
/// trusted; [categories] (from what could be read, or from the store type)
/// still helps when the cashier types the values.
final class OcrUnclear extends ReceiptOcrOutcome {
  const OcrUnclear(this.reason, {required this.categories});
  final UnclearReason reason;
  final CategoryResolution categories;
}

/// Reads a receipt photo on the device with ML Kit (Latin script). No image
/// or text leaves the device here.
class ReceiptOcrService {
  ReceiptOcrService(this._quality, this._categoryResolver);

  final ImageQualityChecker _quality;
  final ItemCategoryResolver _categoryResolver;

  static UnclearReason _reasonFor(ImageQualityIssue issue) => switch (issue) {
    ImageQualityIssue.tooDark => UnclearReason.tooDark,
    ImageQualityIssue.tooBright => UnclearReason.tooBright,
    ImageQualityIssue.tooSmall => UnclearReason.tooSmall,
    ImageQualityIssue.unreadable => UnclearReason.unreadable,
  };

  Future<ReceiptOcrOutcome> process(
    String imagePath,
    Establishment establishment,
  ) async {
    final quality = await _quality.checkImage(imagePath);
    if (!quality.ok) {
      return OcrUnclear(
        _reasonFor(quality.issue!),
        categories: _categoryResolver.resolve(establishment, const []),
      );
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final RecognizedText recognized;
    try {
      recognized = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
    } on PlatformException {
      return OcrUnclear(
        UnclearReason.unreadable,
        categories: _categoryResolver.resolve(establishment, const []),
      );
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
    final rows = ReceiptTextParser.groupIntoRows(lines);
    return interpret(
      rows,
      lineCount: lines.length,
      establishment: establishment,
    );
  }

  /// Turns recognised rows into an outcome. Separate from [process] so it
  /// can be tested without ML Kit.
  ReceiptOcrOutcome interpret(
    List<String> rows, {
    required int lineCount,
    required Establishment establishment,
  }) {
    final categories = _categoryResolver.resolve(establishment, rows);
    if (!_quality.hasEnoughText(lineCount)) {
      return OcrUnclear(UnclearReason.notEnoughText, categories: categories);
    }

    final parsed = ReceiptTextParser.parse(
      rows,
      captureReceiptNumber: AppConfig.enableDuplicateReceiptCheck,
    );
    final purchase = parsed.purchaseCentavos;
    final discount = parsed.discountCentavos;
    if (purchase == null || discount == null) {
      return OcrUnclear(UnclearReason.valuesMissing, categories: categories);
    }
    if (discount > purchase) {
      return OcrUnclear(
        UnclearReason.discountAboveTotal,
        categories: categories,
      );
    }

    return OcrSuccess(
      OcrResult(
        purchaseCentavos: purchase,
        discountCentavos: discount,
        purchaseEstimated: parsed.purchaseEstimated,
        categories: categories.categories,
        categoriesSuggested: categories.suggested,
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
    this.purchaseCentavos,
    this.amountDueCentavos,
    this.purchaseEstimated = false,
    this.discountCentavos,
    this.has5 = false,
    this.has20 = false,
    this.fivePercentCentavos = 0,
    this.twentyPercentLineCount = 0,
    this.receiptNumber,
    this.confidence = 0,
  });

  /// Purchase amount before discounts: the subtotal (or total sales, or a
  /// plain TOTAL printed before the discount lines). When the receipt has
  /// none, the amount due plus the discount, and [purchaseEstimated] is set.
  final int? purchaseCentavos;

  /// What the customer pays. Not the purchase amount minus the discount
  /// when the VAT exemption applies, so the app never shows it as such.
  final int? amountDueCentavos;
  final bool purchaseEstimated;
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
    int? due;
    var duePriority = ReceiptPatterns.totalKeywords.length;
    int? grossBeforeDiscount;
    int? plainTotalBeforeDiscount;
    var discountSeen = false;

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

      // Purchase amount: the first subtotal before any discount line.
      if (!discountSeen &&
          grossBeforeDiscount == null &&
          ReceiptPatterns.grossKeywords.any((k) => k.hasMatch(row)) &&
          !ReceiptPatterns.grossExclusions.hasMatch(row)) {
        grossBeforeDiscount = amountOnOrAfter(i);
      }

      // Amount due: the strongest keyword wins; on a tie the later line wins
      // (it is printed after the subtotal and discounts). A plain TOTAL
      // before any discount line is the purchase amount.
      if (!ReceiptPatterns.totalExclusions.hasMatch(row)) {
        for (var p = 0; p < ReceiptPatterns.totalKeywords.length; p++) {
          if (!ReceiptPatterns.totalKeywords[p].hasMatch(row)) continue;
          final amount = amountOnOrAfter(i);
          if (amount != null) {
            if (p == ReceiptPatterns.plainTotal && !discountSeen) {
              plainTotalBeforeDiscount ??= amount;
            } else if (p <= duePriority) {
              due = amount;
              duePriority = p;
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
        discountSeen = true;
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

    var gross = grossBeforeDiscount ?? plainTotalBeforeDiscount;
    // The purchase amount is never less than what is paid.
    if (gross != null && due != null && due > gross) gross = null;

    int? purchase;
    var estimated = false;
    if (gross != null) {
      purchase = gross;
    } else if (due != null && discount != null) {
      purchase = due + discount;
      estimated = true;
    } else {
      purchase = due;
    }

    var confidence = 0.0;
    if (purchase != null) confidence += 0.45;
    if (discount != null) confidence += 0.45;
    if (purchase != null && discount != null && discount < purchase) {
      confidence += 0.10;
    }
    if (estimated) confidence -= 0.10;

    return ParsedReceipt(
      purchaseCentavos: purchase,
      amountDueCentavos: due,
      purchaseEstimated: estimated,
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

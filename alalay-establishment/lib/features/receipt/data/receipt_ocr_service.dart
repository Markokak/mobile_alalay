import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/discount_rules.dart';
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

/// Both amounts and the discount type were read; the cashier checks them.
final class OcrSuccess extends ReceiptOcrOutcome {
  const OcrSuccess(this.result);
  final OcrResult result;
}

/// The photo is not clear or complete enough. [read] holds only what could
/// be read; the rest stays empty.
final class OcrUnclear extends ReceiptOcrOutcome {
  const OcrUnclear(this.reason, {this.read = const OcrResult()});
  final UnclearReason reason;
  final OcrResult read;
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
    if (!quality.ok) return OcrUnclear(_reasonFor(quality.issue!));

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final RecognizedText recognized;
    try {
      recognized = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
    } on PlatformException {
      return const OcrUnclear(UnclearReason.unreadable);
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
    // Too little text to be a whole receipt: no amount in it is trusted.
    if (!_quality.hasEnoughText(lineCount)) {
      return const OcrUnclear(UnclearReason.notEnoughText);
    }

    final parsed = ReceiptTextParser.parse(
      rows,
      captureReceiptNumber: AppConfig.enableDuplicateReceiptCheck,
    );
    final purchase = parsed.purchaseCentavos;
    final discount = parsed.discountCentavos;
    final categories = _categoryResolver.resolve(establishment, rows);
    final fromReceipt = categories.suggested
        ? const <ItemCategory>[]
        : categories.categories;

    if (purchase != null && discount != null && discount > purchase) {
      // One of the two was misread and nothing tells which, so neither is
      // kept.
      return OcrUnclear(
        UnclearReason.discountAboveTotal,
        read: OcrResult(
          has5: parsed.has5,
          has20: parsed.has20,
          categories: fromReceipt,
          receiptNumber: parsed.receiptNumber,
        ),
      );
    }

    final type = DiscountRules.classify(
      has5: parsed.has5,
      has20: parsed.has20,
    );
    final clear = purchase != null && discount != null && type != null;
    final result = OcrResult(
      purchaseCentavos: purchase,
      discountCentavos: discount,
      has5: parsed.has5,
      has20: parsed.has20,
      // The store type stands in for item names only when the rest of the
      // receipt is clear and the cashier checks it.
      categories: clear ? categories.categories : fromReceipt,
      categoriesSuggested: clear && categories.suggested,
      receiptNumber: parsed.receiptNumber,
    );
    return clear
        ? OcrSuccess(result)
        : OcrUnclear(UnclearReason.valuesMissing, read: result);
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

/// Values found in the text of a receipt. Null means not found.
class ParsedReceipt {
  const ParsedReceipt({
    this.purchaseCentavos,
    this.amountDueCentavos,
    this.discountCentavos,
    this.has5 = false,
    this.has20 = false,
    this.receiptNumber,
  });

  /// Purchase amount before discounts: the subtotal (or total sales, or a
  /// plain TOTAL printed before the discount lines). Only what is printed:
  /// it is not worked out from the amount due.
  final int? purchaseCentavos;

  /// What the customer pays. Not the purchase amount minus the discount
  /// when the VAT exemption applies, so the app never shows it as such.
  final int? amountDueCentavos;
  final int? discountCentavos;
  final bool has5;
  final bool has20;
  final String? receiptNumber;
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

    // The same amount printed twice (detail line and summary) is one
    // discount.
    int sumOf(List<int> amounts) => amounts.toSet().fold(0, (a, b) => a + b);
    final has20 = twentyAmounts.isNotEmpty;
    final int? discount;
    if (has20 || fiveFound) {
      discount = sumOf(twentyAmounts) + fiveSum;
    } else if (genericAmounts.isNotEmpty) {
      // A plain "DISCOUNT" line: the amount is known, 5% or 20% is not.
      discount = sumOf(genericAmounts);
    } else {
      discount = null;
    }

    // A plain TOTAL is the purchase amount only when a discount line comes
    // after it. Without one it may be what is left to pay.
    var purchase =
        grossBeforeDiscount ?? (discountSeen ? plainTotalBeforeDiscount : null);
    // The purchase amount is never 0, and never less than what is paid.
    if (purchase == 0) purchase = null;
    if (purchase != null && due != null && due > purchase) purchase = null;

    return ParsedReceipt(
      purchaseCentavos: purchase,
      amountDueCentavos: due,
      discountCentavos: discount,
      has5: fiveFound,
      has20: has20,
      receiptNumber: receiptNumber,
    );
  }
}

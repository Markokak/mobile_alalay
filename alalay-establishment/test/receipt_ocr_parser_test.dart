import 'package:capstone_alalay/features/auth/domain/auth_session.dart';
import 'package:capstone_alalay/features/receipt/data/image_quality_checker.dart';
import 'package:capstone_alalay/features/receipt/data/item_category_resolver.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('ReceiptTextParser.lastAmount', () {
    test('reads amounts with commas and currency markers', () {
      expect(ReceiptTextParser.lastAmount('TOTAL  ₱1,234.56'), 123456);
      expect(ReceiptTextParser.lastAmount('TOTAL PHP 1,187.50'), 118750);
      expect(ReceiptTextParser.lastAmount('AMOUNT DUE P386.07'), 38607);
    });

    test('takes the last amount on the line', () {
      expect(ReceiptTextParser.lastAmount('2 @ 60.00   120.00'), 12000);
    });

    test('ignores percentages, quantities and dates', () {
      expect(ReceiptTextParser.lastAmount('SC DISC 20%'), isNull);
      expect(ReceiptTextParser.lastAmount('QTY 3'), isNull);
      expect(ReceiptTextParser.lastAmount('25/11/2026 10:42'), isNull);
    });

    test('accepts a decimal comma misread by OCR', () {
      expect(ReceiptTextParser.lastAmount('DISCOUNT 83,93'), 8393);
    });
  });

  group('ReceiptTextParser.parse', () {
    test('pharmacy receipt with a 20% SC discount', () {
      final r = ReceiptTextParser.parse(const [
        'QC HEALTH PHARMACY',
        'OR NO: 000123456',
        'PARACETAMOL 500MG TAB  2  120.00',
        'VITAMIN C 500MG  1  350.00',
        'SUBTOTAL  470.00',
        'LESS: SC DISC 20%  83.93',
        'VAT EXEMPT SALES  419.64',
        'TOTAL AMOUNT DUE  386.07',
        'CASH  500.00',
        'CHANGE  113.93',
      ], captureReceiptNumber: true);

      // The purchase amount before the discount, not the amount due.
      expect(r.purchaseCentavos, 47000);
      expect(r.amountDueCentavos, 38607);
      expect(r.discountCentavos, 8393);
      expect(r.has20, isTrue);
      expect(r.has5, isFalse);
      expect(r.receiptNumber, '000123456');
    });

    test('grocery receipt with a 5% BNPC discount', () {
      final r = ReceiptTextParser.parse(const [
        'RICE 5KG  1  1,250.00',
        'SUBTOTAL  1,250.00',
        'BNPC 5% DISCOUNT  62.50',
        'TOTAL  1,187.50',
      ]);
      expect(r.purchaseCentavos, 125000);
      expect(r.amountDueCentavos, 118750);
      expect(r.discountCentavos, 6250);
      expect(r.has5, isTrue);
      expect(r.has20, isFalse);
    });

    test('receipt mixing 5% and 20% discounts', () {
      final r = ReceiptTextParser.parse(const [
        'SUBTOTAL  2,000.00',
        'SC DISC 20%  200.00',
        'BNPC 5% DISC  25.00',
        'AMOUNT DUE  1,775.00',
      ]);
      expect(r.purchaseCentavos, 200000);
      expect(r.amountDueCentavos, 177500);
      expect(r.discountCentavos, 22500);
      expect(r.has5, isTrue);
      expect(r.has20, isTrue);
    });

    test('amount due outranks a later plain TOTAL line', () {
      final r = ReceiptTextParser.parse(const [
        'PWD DISCOUNT  40.00',
        'AMOUNT DUE  160.00',
        'TOTAL ITEMS  3',
        'TOTAL  200.00',
      ]);
      expect(r.amountDueCentavos, 16000);
    });

    test('no subtotal: the purchase amount stays empty, it is not worked out '
        'from the amount due', () {
      final r = ReceiptTextParser.parse(const [
        'ITEM A  200.00',
        'PWD DISCOUNT  40.00',
        'AMOUNT DUE  160.00',
      ]);
      expect(r.purchaseCentavos, isNull);
      expect(r.amountDueCentavos, 16000);
      expect(r.discountCentavos, 4000);
    });

    test('an amount that cannot be the purchase stays empty', () {
      // Less than what is paid: one of the two was misread.
      final less = ReceiptTextParser.parse(const [
        'SUBTOTAL  47.00',
        'SC DISC 20%  83.93',
        'AMOUNT DUE  386.07',
      ]);
      expect(less.purchaseCentavos, isNull);

      final zero = ReceiptTextParser.parse(const [
        'SUBTOTAL  0.00',
        'SC DISC 20%  0.00',
      ]);
      expect(zero.purchaseCentavos, isNull);
      expect(zero.discountCentavos, isNull);
    });

    test('a plain TOTAL before the discount lines is the purchase', () {
      final r = ReceiptTextParser.parse(const [
        'ITEM A  250.00',
        'TOTAL  250.00',
        'SC DISC 20%  41.67',
        'AMOUNT DUE  208.33',
      ]);
      expect(r.purchaseCentavos, 25000);
      expect(r.amountDueCentavos, 20833);
      expect(r.discountCentavos, 4167);
    });

    test('BIR format: total sales, VAT line, SC/PWD discount, amount due', () {
      final r = ReceiptTextParser.parse(const [
        'TOTAL SALES (VAT INCLUSIVE)  470.00',
        'LESS: VAT  50.36',
        'LESS: SC/PWD DISCOUNT  83.93',
        'AMOUNT DUE  335.71',
      ]);
      expect(r.purchaseCentavos, 47000);
      // "LESS: VAT" is not a discount.
      expect(r.discountCentavos, 8393);
      expect(r.amountDueCentavos, 33571);
      expect(r.has20, isTrue);
    });

    test('label and amount printed on separate lines', () {
      final r = ReceiptTextParser.parse(const [
        'SUBTOTAL',
        '470.00',
        'SENIOR CITIZEN DISCOUNT',
        '83.93',
        'TOTAL AMOUNT DUE',
        '₱ 386.07',
      ]);
      expect(r.purchaseCentavos, 47000);
      expect(r.discountCentavos, 8393);
      expect(r.amountDueCentavos, 38607);
      expect(r.has20, isTrue);
    });

    test('the same 20% amount printed twice counts once', () {
      final r = ReceiptTextParser.parse(const [
        'SC DISC 20%  100.00',
        'TOTAL  400.00',
        'SC/PWD DISCOUNT  100.00',
      ]);
      expect(r.discountCentavos, 10000);
    });

    test('two different 20% discounts are added', () {
      final r = ReceiptTextParser.parse(const [
        'SC DISC 20%  100.00',
        'SC DISC 20%  80.00',
        'TOTAL  720.00',
      ]);
      expect(r.discountCentavos, 18000);
    });

    test('a plain DISCOUNT line gives the amount, but no rate', () {
      final r = ReceiptTextParser.parse(const [
        'SUBTOTAL  470.00',
        'DISCOUNT  83.93',
        'AMOUNT DUE  386.07',
      ]);
      expect(r.discountCentavos, 8393);
      expect(r.has20, isFalse);
      expect(r.has5, isFalse);
    });

    test('VAT-exempt and ID lines are not discounts', () {
      final r = ReceiptTextParser.parse(const [
        'SC/PWD VAT EXEMPT SALES  419.64',
        'SC/PWD ID NO: 12345',
        'TOTAL  470.00',
      ]);
      expect(r.discountCentavos, isNull);
    });

    test('a plain TOTAL without a discount line may be what is left to pay, '
        'so the purchase stays empty', () {
      final r = ReceiptTextParser.parse(const [
        'ITEM 1  100.00',
        'TOTAL  100.00',
      ]);
      expect(r.purchaseCentavos, isNull);
      expect(r.discountCentavos, isNull);
    });

    test('receipt number is skipped unless requested', () {
      final r = ReceiptTextParser.parse(const [
        'OR NO: 000123456',
        'TOTAL 1.00',
      ]);
      expect(r.receiptNumber, isNull);
    });
  });

  group('ReceiptOcrService.interpret: a value that was not read stays '
      'empty', () {
    final service = ReceiptOcrService(
      const ImageQualityChecker(),
      const FallbackItemCategoryResolver(
        KeywordItemCategoryResolver(),
        BusinessTypeItemCategoryResolver(),
      ),
    );
    ReceiptOcrOutcome interpret(List<String> rows, {int lineCount = 20}) =>
        service.interpret(
          rows,
          lineCount: lineCount,
          establishment: Establishment.fromJson(establishmentJson()),
        );
    OcrUnclear unclearOf(List<String> rows, {int lineCount = 20}) =>
        interpret(rows, lineCount: lineCount) as OcrUnclear;

    test('a clear receipt', () {
      final outcome = interpret(const [
        'PARACETAMOL 500MG TAB  2  120.00',
        'SUBTOTAL  470.00',
        'LESS: SC DISC 20%  83.93',
        'TOTAL AMOUNT DUE  386.07',
      ]);
      final read = (outcome as OcrSuccess).result;
      expect(read.purchaseCentavos, 47000);
      expect(read.discountCentavos, 8393);
      expect((read.has5, read.has20), (false, true));
      expect(read.categories, [ItemCategory.medicine]);
      expect(read.categoriesSuggested, isFalse);
    });

    test('clear, but no item name: the category comes from the store type '
        'and says so', () {
      final outcome = interpret(const [
        'ITEM 0001  470.00',
        'SUBTOTAL  470.00',
        'SC DISC 20%  83.93',
      ]);
      final read = (outcome as OcrSuccess).result;
      expect(read.categories, [ItemCategory.medicine]);
      expect(read.categoriesSuggested, isTrue);
    });

    test('5% and 20% on one receipt', () {
      final outcome = interpret(const [
        'SUBTOTAL  2,000.00',
        'SC DISC 20%  200.00',
        'BNPC 5% DISC  25.00',
      ]);
      final read = (outcome as OcrSuccess).result;
      expect((read.has5, read.has20), (true, true));
      expect(read.discountCentavos, 22500);
    });

    for (final (name, rows, purchase, discount, has20) in [
      ('the total', const ['SC DISC 20%  83.93'], null, 8393, true),
      ('the discount', const ['SUBTOTAL  470.00'], 47000, null, false),
      (
        'the rate',
        const ['SUBTOTAL  470.00', 'DISCOUNT  83.93'],
        47000,
        8393,
        false,
      ),
    ]) {
      test('$name is missing', () {
        final outcome = unclearOf(rows);
        expect(outcome.reason, UnclearReason.valuesMissing);
        expect(outcome.read.purchaseCentavos, purchase);
        expect(outcome.read.discountCentavos, discount);
        expect(outcome.read.has20, has20);
        // Nothing stands in for item names that were not read.
        expect(outcome.read.categories, isEmpty);
      });
    }

    test('a discount above the total: neither amount is kept', () {
      final outcome = unclearOf(const [
        'SUBTOTAL  47.00',
        'SC DISC 20%  83.93',
      ]);
      expect(outcome.reason, UnclearReason.discountAboveTotal);
      expect(outcome.read.purchaseCentavos, isNull);
      expect(outcome.read.discountCentavos, isNull);
    });

    test('too little text for a whole receipt: nothing is kept', () {
      final outcome = unclearOf(const [
        'SUBTOTAL  470.00',
        'SC DISC 20%  83.93',
      ], lineCount: 1);
      expect(outcome.reason, UnclearReason.notEnoughText);
      expect(outcome.read.purchaseCentavos, isNull);
      expect(outcome.read.discountCentavos, isNull);
      expect(outcome.read.categories, isEmpty);
    });
  });

  group('ReceiptTextParser.groupIntoRows', () {
    test('joins columns that share a line, left to right', () {
      final rows = ReceiptTextParser.groupIntoRows(const [
        OcrLine(text: '386.07', left: 300, top: 102, right: 360, bottom: 121),
        OcrLine(text: 'TOTAL', left: 10, top: 100, right: 80, bottom: 120),
        OcrLine(text: 'CASH', left: 10, top: 130, right: 60, bottom: 150),
        OcrLine(text: '500.00', left: 300, top: 131, right: 360, bottom: 150),
      ]);
      expect(rows, ['TOTAL  386.07', 'CASH  500.00']);
    });

    test('returns nothing for no lines', () {
      expect(ReceiptTextParser.groupIntoRows(const []), isEmpty);
    });
  });
}

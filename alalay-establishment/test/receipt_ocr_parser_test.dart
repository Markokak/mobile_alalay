import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';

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
      expect(r.purchaseEstimated, isFalse);
      expect(r.amountDueCentavos, 38607);
      expect(r.discountCentavos, 8393);
      expect(r.has20, isTrue);
      expect(r.has5, isFalse);
      expect(r.twentyPercentLineCount, 1);
      expect(r.receiptNumber, '000123456');
      expect(r.confidence, 1.0);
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
      expect(r.fivePercentCentavos, 6250);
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
      expect(r.fivePercentCentavos, 2500);
    });

    test('amount due outranks a later plain TOTAL line', () {
      final r = ReceiptTextParser.parse(const [
        'PWD DISCOUNT  40.00',
        'AMOUNT DUE  160.00',
        'TOTAL ITEMS  3',
        'TOTAL  200.00',
      ]);
      expect(r.amountDueCentavos, 16000);
      // No subtotal: the purchase is the amount due plus the discount, and
      // the cashier is asked to check it.
      expect(r.purchaseCentavos, 20000);
      expect(r.purchaseEstimated, isTrue);
    });

    test('a plain TOTAL before the discount lines is the purchase', () {
      final r = ReceiptTextParser.parse(const [
        'ITEM A  250.00',
        'TOTAL  250.00',
        'SC DISC 20%  41.67',
        'AMOUNT DUE  208.33',
      ]);
      expect(r.purchaseCentavos, 25000);
      expect(r.purchaseEstimated, isFalse);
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
      expect(r.purchaseEstimated, isFalse);
      expect(r.confidence, 1.0);
    });

    test('label and amount printed on separate lines', () {
      final r = ReceiptTextParser.parse(const [
        'SENIOR CITIZEN DISCOUNT',
        '83.93',
        'TOTAL AMOUNT DUE',
        '₱ 386.07',
      ]);
      expect(r.amountDueCentavos, 38607);
      expect(r.discountCentavos, 8393);
      expect(r.purchaseCentavos, 47000);
      expect(r.purchaseEstimated, isTrue);
      expect(r.has20, isTrue);
    });

    test('the same 20% amount printed twice counts once', () {
      final r = ReceiptTextParser.parse(const [
        'SC DISC 20%  100.00',
        'TOTAL  400.00',
        'SC/PWD DISCOUNT  100.00',
      ]);
      expect(r.discountCentavos, 10000);
      expect(r.twentyPercentLineCount, 1);
    });

    test('two different 20% discounts are reported', () {
      final r = ReceiptTextParser.parse(const [
        'SC DISC 20%  100.00',
        'PWD DISC 20%  80.00',
        'TOTAL  720.00',
      ]);
      expect(r.twentyPercentLineCount, 2);
    });

    test('VAT-exempt and ID lines are not discounts', () {
      final r = ReceiptTextParser.parse(const [
        'SC/PWD VAT EXEMPT SALES  419.64',
        'SC/PWD ID NO: 12345',
        'TOTAL  470.00',
      ]);
      expect(r.discountCentavos, isNull);
      expect(r.purchaseCentavos, 47000);
    });

    test('incomplete receipt: no discount found', () {
      final r = ReceiptTextParser.parse(const [
        'ITEM 1  100.00',
        'TOTAL  100.00',
      ]);
      expect(r.purchaseCentavos, 10000);
      expect(r.discountCentavos, isNull);
      expect(r.confidence, lessThan(1));
    });

    test('receipt number is skipped unless requested', () {
      final r = ReceiptTextParser.parse(const [
        'OR NO: 000123456',
        'TOTAL 1.00',
      ]);
      expect(r.receiptNumber, isNull);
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

import 'package:capstone_alalay/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.parseToCentavos', () {
    final cases = <String, int?>{
      '₱1,234.56': 123456,
      'PHP 1,234.5': 123450,
      'P 99.99': 9999,
      '1234': 123400,
      '0.50': 50,
      '12,50': 1250, // OCR decimal comma
      '1,250': 125000, // thousands comma
      '1.234.56': 123456,
      '(12.00)': -1200,
      '-12.00': -1200,
      '12.00-': -1200,
      '0.005': 1, // rounds half up
      '0.004': 0,
      '': null,
      'abc': null,
      '₱': null,
    };
    cases.forEach((input, expected) {
      test('"$input" → $expected', () {
        expect(Money.parseToCentavos(input), expected);
      });
    });
  });

  group('Money formatting', () {
    test('formats centavos as pesos', () {
      expect(Money.format(123456), '₱1,234.56');
      expect(Money.format(0), '₱0.00');
      expect(Money.format(5), '₱0.05');
    });

    test('plain editable text', () {
      expect(Money.toPlain(123456), '1234.56');
      expect(Money.toPlain(5), '0.05');
      expect(Money.toPlain(-150), '-1.50');
    });

    test('pesos to centavos avoids float drift', () {
      expect(Money.fromPesos(125.00), 12500);
      expect(Money.fromPesos(0.1 + 0.2), 30);
      expect(Money.fromPesos(2500.00), 250000);
    });

    test('parse and format round-trip', () {
      for (final c in [1, 99, 100, 12345, 9999999]) {
        expect(Money.parseToCentavos(Money.format(c)), c);
        expect(Money.parseToCentavos(Money.toPlain(c)), c);
      }
    });
  });
}

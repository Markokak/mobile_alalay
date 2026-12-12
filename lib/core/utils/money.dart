import 'package:intl/intl.dart';

/// Money is stored and computed as integer centavos everywhere.
abstract final class Money {
  static final NumberFormat _format = NumberFormat.currency(
    locale: 'en_PH',
    symbol: '₱',
    decimalDigits: 2,
  );

  /// `123456` → `₱1,234.56`
  static String format(int centavos) => _format.format(centavos / 100);

  static int fromPesos(double pesos) => (pesos * 100).round();

  /// `123456` → `1234.56`, for editable fields.
  static String toPlain(int centavos) {
    final sign = centavos < 0 ? '-' : '';
    final abs = centavos.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// Tolerance from [AppConfig.amountTolerance], in centavos.
  static int toleranceCentavos(double pesos) => fromPesos(pesos);

  static final RegExp _currency = RegExp(r'PHP|₱|\bP(?=\s*[\d(])');

  /// Parses user or OCR text into centavos. Handles `₱`, `PHP`, a leading `P`,
  /// thousands separators (comma or space), 1 to 2 decimals and negatives
  /// written as `-12.00`, `12.00-` or `(12.00)`. Returns null when no amount
  /// can be read.
  static int? parseToCentavos(String input) {
    var s = input.toUpperCase().replaceAll(_currency, '').trim();
    if (s.isEmpty) return null;

    final negative =
        s.startsWith('-') ||
        s.endsWith('-') ||
        (s.startsWith('(') && s.endsWith(')'));

    s = s.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (s.isEmpty || !RegExp(r'\d').hasMatch(s)) return null;

    // A comma followed by exactly two final digits and no dot is a decimal
    // comma (OCR sometimes reads "12.50" as "12,50").
    if (!s.contains('.') && RegExp(r',\d{2}$').hasMatch(s)) {
      final i = s.lastIndexOf(',');
      s = '${s.substring(0, i)}.${s.substring(i + 1)}';
    }
    s = s.replaceAll(',', '');

    // Several dots: only the last one is decimal.
    final lastDot = s.lastIndexOf('.');
    String whole;
    String fraction;
    if (lastDot == -1) {
      whole = s;
      fraction = '';
    } else {
      whole = s.substring(0, lastDot).replaceAll('.', '');
      fraction = s.substring(lastDot + 1);
    }
    if (whole.isEmpty) whole = '0';
    if (fraction.length > 2) {
      // Round half up on the third decimal.
      final third = int.parse(fraction[2]);
      fraction = fraction.substring(0, 2);
      final value = int.parse(whole) * 100 + int.parse(fraction);
      final rounded = third >= 5 ? value + 1 : value;
      return negative ? -rounded : rounded;
    }
    fraction = fraction.padRight(2, '0');
    final value = int.parse(whole) * 100 + int.parse(fraction);
    return negative ? -value : value;
  }
}

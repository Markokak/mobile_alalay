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
}

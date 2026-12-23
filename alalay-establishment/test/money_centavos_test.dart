import 'package:capstone_alalay/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('centavos are shown as pesos', () {
    expect(Money.format(123456), '₱1,234.56');
    expect(Money.format(5), '₱0.05');
    // A day without discounts has a total of zero.
    expect(Money.format(0), '₱0.00');
  });
}

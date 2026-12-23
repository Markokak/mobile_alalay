import 'package:capstone_alalay/features/receipt/domain/discount_rules.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the discount type comes from the markers on the receipt', () {
    expect(
      DiscountRules.classify(has5: false, has20: true),
      DiscountType.twenty,
    );
    expect(DiscountRules.classify(has5: true, has20: false), DiscountType.five);
    expect(DiscountRules.classify(has5: true, has20: true), DiscountType.mixed);
  });

  test('never assumes 20% when the receipt shows no rate', () {
    expect(DiscountRules.classify(has5: false, has20: false), isNull);
  });
}

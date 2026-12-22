import 'package:capstone_alalay/features/auth/domain/auth_session.dart';
import 'package:capstone_alalay/features/receipt/data/item_category_resolver.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Establishment store(String businessType) => Establishment.fromJson({
  ...establishmentJson(),
  'businessType': businessType,
});

void main() {
  const keywords = KeywordItemCategoryResolver();
  const byStoreType = BusinessTypeItemCategoryResolver();
  const resolver = FallbackItemCategoryResolver(keywords, byStoreType);

  group('item names on the receipt', () {
    test('medicine from dose units and generic names', () {
      final r = keywords.resolve(store('grocery'), const [
        'PARACETAMOL 500MG TAB  2  120.00',
        'AMLODIPINE 5 MG  1  80.00',
      ]);
      expect(r.categories, [ItemCategory.medicine]);
      expect(r.suggested, isFalse);
    });

    test('BNPC from basic goods, in English and Filipino', () {
      final r = keywords.resolve(store('pharmacy'), const [
        'BIGAS 5KG  1  250.00',
        'SARDINES 155G  2  44.00',
      ]);
      expect(r.categories, [ItemCategory.bnpc]);
    });

    test('rice served as a meal is food, not BNPC', () {
      final r = keywords.resolve(store('restaurant'), const [
        'CHICKEN RICE MEAL  1  150.00',
        'EXTRA RICE  1  25.00',
      ]);
      expect(r.categories, [ItemCategory.food]);
    });

    test('several kinds of items give several categories', () {
      final r = keywords.resolve(store('other'), const [
        'VITAMIN C 500MG  1  350.00',
        'EVAP MILK  2  60.00',
      ]);
      expect(r.categories, [ItemCategory.medicine, ItemCategory.bnpc]);
    });

    test('totals, discounts and payment lines are not items', () {
      final r = keywords.resolve(store('pharmacy'), const [
        'SUBTOTAL  470.00',
        'LESS: SC DISC 20%  83.93',
        'CASH  500.00',
        'TOTAL AMOUNT DUE  386.07',
      ]);
      expect(r.isEmpty, isTrue);
    });
  });

  group('no keyword matched: suggestion from the store type', () {
    for (final (type, expected) in [
      ('pharmacy', ItemCategory.medicine),
      ('grocery', ItemCategory.bnpc),
      ('restaurant', ItemCategory.food),
      ('other', ItemCategory.general),
    ]) {
      test('$type → ${expected.name}', () {
        final r = resolver.resolve(store(type), const ['ITEM 0001  100.00']);
        expect(r.categories, [expected]);
        expect(r.suggested, isTrue);
      });
    }

    test('keywords win over the store type', () {
      final r = resolver.resolve(store('pharmacy'), const [
        'COOKING OIL 1L  1  95.00',
      ]);
      expect(r.categories, [ItemCategory.bnpc]);
      expect(r.suggested, isFalse);
    });

    test('an unreadable photo still gets the store suggestion', () {
      final r = resolver.resolve(store('grocery'), const []);
      expect(r.categories, [ItemCategory.bnpc]);
      expect(r.suggested, isTrue);
    });
  });
}

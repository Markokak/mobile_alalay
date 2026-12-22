import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:capstone_alalay/features/transactions/domain/transaction_filters.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/samples.dart';

void main() {
  // Noon on 22 Dec 2026 in Manila.
  final now = DateTime.utc(2026, 12, 22, 4);
  final items = sampleHistory().map(DiscountTransaction.fromJson).toList();

  List<String> refs(List<DiscountTransaction> list) => [
    for (final t in list) t.reference,
  ];

  group('DateFilter (Manila days)', () {
    test('Today starts at 00:00 in Manila, not at 00:00 UTC', () {
      const today = DateFilter(DatePreset.today);
      // 00:30 on 22 Dec in Manila is 16:30 UTC on 21 Dec.
      expect(today.matches(DateTime.utc(2026, 12, 21, 16, 30), now), isTrue);
      // 23:30 on 21 Dec in Manila.
      expect(today.matches(DateTime.utc(2026, 12, 21, 15, 30), now), isFalse);
    });

    test('last 7 days include today and the 6 days before', () {
      const last7 = DateFilter(DatePreset.last7);
      expect(last7.matches(DateTime.utc(2026, 12, 16, 0), now), isTrue);
      expect(last7.matches(DateTime.utc(2026, 12, 15, 0), now), isFalse);
    });

    test('a custom range is inclusive at both ends', () {
      final range = DateFilter.custom(
        DateTime.utc(2026, 12, 18),
        DateTime.utc(2026, 12, 21),
      );
      expect(range.matches(DateTime.utc(2026, 12, 17, 16), now), isTrue);
      expect(range.matches(DateTime.utc(2026, 12, 21, 15, 59), now), isTrue);
      expect(range.matches(DateTime.utc(2026, 12, 21, 16), now), isFalse);
    });
  });

  group('TransactionFilter', () {
    test('Discount History: card type and status', () {
      const pwd = TransactionFilter(cardType: CardType.pwd);
      expect(refs(pwd.discounts(items, now)), ['ALY-26-0000012']);

      const review = TransactionFilter(status: ReceiptStatus.needsReview);
      expect(refs(review.discounts(items, now)), ['ALY-26-0000012']);
    });

    test('Receipts: only records with a photo; OR number is searchable', () {
      const all = TransactionFilter();
      expect(refs(all.receipts(items, now)), isNot(contains('ALY-26-0000014')));

      const byOr = TransactionFilter(query: '55501');
      expect(refs(byOr.receipts(items, now)), ['ALY-26-0000011']);
      // The OR number is not a Discount History search field.
      expect(byOr.discounts(items, now), isEmpty);
    });

    test('search by reference, name and the visible end of the card', () {
      expect(
        refs(const TransactionFilter(query: '0000013').discounts(items, now)),
        ['ALY-26-0000013'],
      );
      expect(
        refs(const TransactionFilter(query: 'jose').discounts(items, now)),
        ['ALY-26-0000012'],
      );
      expect(
        refs(const TransactionFilter(query: '*042').discounts(items, now)),
        ['ALY-26-0000012'],
      );
    });

    test('newest first', () {
      expect(refs(const TransactionFilter().discounts(items, now)), [
        'ALY-26-0000011',
        'ALY-26-0000012',
        'ALY-26-0000013',
        'ALY-26-0000014',
      ]);
    });

    test('isActive and clearing a filter', () {
      const none = TransactionFilter();
      expect(none.isActive, isFalse);
      final pwd = none.copyWith(cardType: CardType.pwd);
      expect(pwd.isActive, isTrue);
      expect(pwd.copyWith(clearCardType: true).isActive, isFalse);
    });
  });

  test('groupByManilaDay: newest day first, by the Manila date', () {
    final groups = groupByManilaDay(items);
    expect(
      [for (final (day, _) in groups) day],
      [
        DateTime.utc(2026, 12, 22),
        DateTime.utc(2026, 12, 21),
        DateTime.utc(2026, 12, 18),
      ],
    );
    expect(refs(groups.first.$2), ['ALY-26-0000011', 'ALY-26-0000012']);
  });
}

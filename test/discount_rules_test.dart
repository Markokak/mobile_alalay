import 'package:capstone_alalay/core/config/app_config.dart';
import 'package:capstone_alalay/core/utils/date_format.dart';
import 'package:capstone_alalay/features/receipt/domain/discount_rules.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('classification', () {
    test('discount type from OCR markers', () {
      expect(
        DiscountRules.classify(has5: false, has20: true),
        DiscountType.twenty,
      );
      expect(
        DiscountRules.classify(has5: true, has20: false),
        DiscountType.five,
      );
      expect(
        DiscountRules.classify(has5: true, has20: true),
        DiscountType.mixed,
      );
    });

    test('only mixed receipts need review', () {
      expect(
        DiscountRules.statusFor(DiscountType.mixed),
        ReceiptStatus.needsReview,
      );
      expect(DiscountRules.statusFor(DiscountType.twenty), ReceiptStatus.ok);
      expect(DiscountRules.statusFor(DiscountType.five), ReceiptStatus.ok);
    });
  });

  group('weekly BNPC cap (no carry-over)', () {
    test('cap comes from AppConfig', () {
      expect(
        DiscountRules.bnpcWeeklyCapCentavos,
        (AppConfig.bnpcWeeklyCapDiscount * 100).round(),
      );
      expect(AppConfig.bnpcCarryOver, isFalse);
    });

    test('reaching the cap exactly is allowed', () {
      expect(
        DiscountRules.exceedsBnpcWeeklyCap(
          usedThisWeekCentavos: 10000,
          newBnpcCentavos: 2500,
        ),
        isFalse,
      );
    });

    test('going past the cap is flagged', () {
      expect(
        DiscountRules.exceedsBnpcWeeklyCap(
          usedThisWeekCentavos: 10000,
          newBnpcCentavos: 2502,
        ),
        isTrue,
      );
    });

    test('no BNPC discount never exceeds', () {
      expect(
        DiscountRules.exceedsBnpcWeeklyCap(
          usedThisWeekCentavos: 99999,
          newBnpcCentavos: 0,
        ),
        isFalse,
      );
    });

    test('BNPC portion by discount type', () {
      expect(
        DiscountRules.bnpcPortion(
          type: DiscountType.five,
          discountCentavos: 6250,
          ocrFivePercentCentavos: 0,
        ),
        6250,
      );
      expect(
        DiscountRules.bnpcPortion(
          type: DiscountType.mixed,
          discountCentavos: 22500,
          ocrFivePercentCentavos: 2500,
        ),
        2500,
      );
      expect(
        DiscountRules.bnpcPortion(
          type: DiscountType.twenty,
          discountCentavos: 8393,
          ocrFivePercentCentavos: 0,
        ),
        0,
      );
    });
  });

  group('validate', () {
    List<RuleIssue> run({
      int total = 47000,
      int discount = 8393,
      DiscountType type = DiscountType.twenty,
      int twentyLines = 1,
      int usedBnpc = 0,
      int bnpcPortion = 0,
      int cards = 1,
    }) => DiscountRules.validate(
      totalCentavos: total,
      discountCentavos: discount,
      discountType: type,
      twentyPercentLineCount: twentyLines,
      usedBnpcThisWeekCentavos: usedBnpc,
      bnpcPortionCentavos: bnpcPortion,
      cardCount: cards,
    );

    Iterable<String> codes(List<RuleIssue> issues) => issues.map((i) => i.code);

    test('a normal 20% receipt passes', () {
      expect(run(), isEmpty);
    });

    test('discount above total is blocking', () {
      final issues = run(total: 1000, discount: 2000);
      expect(codes(issues), contains('discount_above_total'));
      expect(issues.first.severity, RuleSeverity.blocking);
    });

    test('missing values are blocking', () {
      expect(
        codes(run(total: 0, discount: 0)),
        containsAll(['total_missing', 'discount_missing']),
      );
    });

    test('more than one 20% discount is blocking', () {
      expect(codes(run(twentyLines: 2)), contains('single_twenty'));
    });

    test('more than one card is blocking', () {
      expect(codes(run(cards: 2)), contains('single_card'));
    });

    test('BNPC cap overrun is only a warning', () {
      final issues = run(
        total: 300000,
        discount: 5000,
        type: DiscountType.five,
        usedBnpc: 10000,
        bnpcPortion: 5000,
      );
      expect(issues, hasLength(1));
      expect(issues.single.code, 'bnpc_cap');
      expect(issues.single.severity, RuleSeverity.warning);
    });
  });

  group('week definition', () {
    test('week starts on AppConfig.weekStartsOn (Monday)', () {
      // 25 Nov 2026 is a Wednesday.
      expect(
        AppDates.startOfWeek(DateTime(2026, 11, 25, 15)),
        DateTime(2026, 11, 23),
      );
      expect(
        AppDates.startOfWeek(DateTime(2026, 11, 23)),
        DateTime(2026, 11, 23),
      );
      expect(
        AppDates.startOfWeek(DateTime(2026, 11, 29, 23, 59)),
        DateTime(2026, 11, 23),
      );
    });

    test('another start day can be configured', () {
      expect(
        AppDates.startOfWeek(
          DateTime(2026, 11, 25),
          weekStartsOn: DateTime.sunday,
        ),
        DateTime(2026, 11, 22),
      );
    });
  });
}

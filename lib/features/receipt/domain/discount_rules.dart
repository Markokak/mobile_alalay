import '../../../core/config/app_config.dart';
import '../../../core/utils/money.dart';
import '../../transactions/domain/discount_transaction.dart';

enum RuleSeverity { blocking, warning }

class RuleIssue {
  const RuleIssue(this.severity, this.code, this.message);
  final RuleSeverity severity;
  final String code;
  final String message;
}

/// Discount rules taken from [AppConfig]. Pure functions, unit tested.
abstract final class DiscountRules {
  static int get bnpcWeeklyCapCentavos =>
      Money.fromPesos(AppConfig.bnpcWeeklyCapDiscount);

  static int get toleranceCentavos =>
      Money.toleranceCentavos(AppConfig.amountTolerance);

  static DiscountType classify({required bool has5, required bool has20}) {
    if (has5 && has20) return DiscountType.mixed;
    if (has5) return DiscountType.five;
    return DiscountType.twenty;
  }

  /// Receipts mixing 5% and 20% discounts are saved for review.
  static ReceiptStatus statusFor(DiscountType type) =>
      type == DiscountType.mixed ? ReceiptStatus.needsReview : ReceiptStatus.ok;

  /// The part of the discount that counts toward the weekly BNPC cap.
  static int bnpcPortion({
    required DiscountType type,
    required int discountCentavos,
    required int ocrFivePercentCentavos,
  }) => switch (type) {
    DiscountType.five => discountCentavos,
    DiscountType.mixed => ocrFivePercentCentavos,
    DiscountType.twenty => 0,
  };

  /// True when [newBnpcCentavos] pushes the cardholder past the weekly cap.
  /// No carry-over: unused cap from earlier weeks is ignored.
  static bool exceedsBnpcWeeklyCap({
    required int usedThisWeekCentavos,
    required int newBnpcCentavos,
  }) {
    if (newBnpcCentavos <= 0) return false;
    return usedThisWeekCentavos + newBnpcCentavos >
        bnpcWeeklyCapCentavos + toleranceCentavos;
  }

  /// Checks the values about to be saved. Blocking issues stop the save;
  /// warnings are shown but do not.
  static List<RuleIssue> validate({
    required int totalCentavos,
    required int discountCentavos,
    required DiscountType discountType,
    required int twentyPercentLineCount,
    required int usedBnpcThisWeekCentavos,
    required int bnpcPortionCentavos,
    int cardCount = 1,
  }) {
    final issues = <RuleIssue>[];
    if (totalCentavos <= 0) {
      issues.add(
        const RuleIssue(
          RuleSeverity.blocking,
          'total_missing',
          'Enter the receipt total.',
        ),
      );
    }
    if (discountCentavos <= 0) {
      issues.add(
        const RuleIssue(
          RuleSeverity.blocking,
          'discount_missing',
          'Enter the discount amount.',
        ),
      );
    }
    if (totalCentavos > 0 &&
        discountCentavos > totalCentavos + toleranceCentavos) {
      issues.add(
        const RuleIssue(
          RuleSeverity.blocking,
          'discount_above_total',
          'The discount cannot be more than the total.',
        ),
      );
    }
    if (cardCount != 1) {
      issues.add(
        const RuleIssue(
          RuleSeverity.blocking,
          'single_card',
          'One transaction can use only one card.',
        ),
      );
    }
    if (twentyPercentLineCount > 1) {
      issues.add(
        const RuleIssue(
          RuleSeverity.blocking,
          'single_twenty',
          'Only one 20% discount is allowed per transaction. '
              'Retake the photo or correct the values.',
        ),
      );
    }
    if (discountType != DiscountType.twenty &&
        exceedsBnpcWeeklyCap(
          usedThisWeekCentavos: usedBnpcThisWeekCentavos,
          newBnpcCentavos: bnpcPortionCentavos,
        )) {
      issues.add(
        RuleIssue(
          RuleSeverity.warning,
          'bnpc_cap',
          'This 5% discount goes past the weekly BNPC limit of '
              '${Money.format(bnpcWeeklyCapCentavos)} for this cardholder '
              '(already used ${Money.format(usedBnpcThisWeekCentavos)} this week).',
        ),
      );
    }
    return issues;
  }
}

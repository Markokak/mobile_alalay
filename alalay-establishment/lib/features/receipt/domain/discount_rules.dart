import '../../../core/config/app_config.dart';
import '../../../core/utils/money.dart';
import '../../transactions/domain/discount_transaction.dart';

enum RuleSeverity { blocking, warning }

/// What the check before saving found. Words for each live in the language
/// files.
enum RuleCode {
  /// No purchase amount.
  totalMissing,

  /// No discount amount.
  discountMissing,

  /// The discount is more than the purchase amount.
  discountAboveTotal,

  /// Typed values without a discount type.
  discountTypeMissing,

  /// One transaction uses one card.
  singleCard,

  /// The receipt shows more than one 20% discount line (often one per item).
  /// Saved for review; never blocks.
  multipleTwenty,

  /// The 5% discount goes past the weekly BNPC cap. Information only.
  bnpcCap,
}

class RuleIssue {
  const RuleIssue(this.severity, this.code);
  final RuleSeverity severity;
  final RuleCode code;

  bool get blocking => severity == RuleSeverity.blocking;
}

/// Discount rules taken from [AppConfig]. Pure functions, unit tested.
abstract final class DiscountRules {
  /// The weekly BNPC cap when the card check did not send one.
  static int get bnpcWeeklyCapCentavos =>
      Money.fromPesos(AppConfig.bnpcWeeklyCapDiscount);

  static int get toleranceCentavos =>
      Money.toleranceCentavos(AppConfig.amountTolerance);

  /// The discount type the receipt shows, or null when it shows neither a
  /// 5% nor a 20% marker. Never assumes 20%.
  static DiscountType? classify({required bool has5, required bool has20}) {
    if (has5 && has20) return DiscountType.mixed;
    if (has5) return DiscountType.five;
    if (has20) return DiscountType.twenty;
    return null;
  }

  /// Saved for review when the receipt mixes 5% and 20% discounts, when the
  /// cashier typed the values because the photo stayed unclear, or when the
  /// receipt shows more than one 20% line. The server can raise the status
  /// further but never lowers it.
  static ReceiptStatus statusFor(
    DiscountType type, {
    bool typedByCashier = false,
    int twentyPercentLineCount = 0,
  }) =>
      type == DiscountType.mixed || typedByCashier || twentyPercentLineCount > 1
      ? ReceiptStatus.needsReview
      : ReceiptStatus.ok;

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
  /// No carry-over: unused cap from earlier weeks is ignored. [capCentavos]
  /// is the cap the server sent with the card check, when it sent one.
  static bool exceedsBnpcWeeklyCap({
    required int usedThisWeekCentavos,
    required int newBnpcCentavos,
    int? capCentavos,
  }) {
    if (newBnpcCentavos <= 0) return false;
    final cap = capCentavos ?? bnpcWeeklyCapCentavos;
    return usedThisWeekCentavos + newBnpcCentavos > cap + toleranceCentavos;
  }

  /// Checks the values about to be saved. Blocking issues stop the save;
  /// warnings are shown and never stop it.
  static List<RuleIssue> validate({
    required int totalCentavos,
    required int discountCentavos,
    required DiscountType? discountType,
    required int twentyPercentLineCount,
    required int usedBnpcThisWeekCentavos,
    required int bnpcPortionCentavos,
    int? bnpcCapCentavos,
    int cardCount = 1,
  }) {
    final issues = <RuleIssue>[];
    if (totalCentavos <= 0) {
      issues.add(const RuleIssue(RuleSeverity.blocking, RuleCode.totalMissing));
    }
    if (discountCentavos <= 0) {
      issues.add(
        const RuleIssue(RuleSeverity.blocking, RuleCode.discountMissing),
      );
    }
    if (totalCentavos > 0 &&
        discountCentavos > totalCentavos + toleranceCentavos) {
      issues.add(
        const RuleIssue(RuleSeverity.blocking, RuleCode.discountAboveTotal),
      );
    }
    if (discountType == null) {
      issues.add(
        const RuleIssue(RuleSeverity.blocking, RuleCode.discountTypeMissing),
      );
    }
    if (cardCount != 1) {
      issues.add(const RuleIssue(RuleSeverity.blocking, RuleCode.singleCard));
    }
    if (twentyPercentLineCount > 1) {
      issues.add(
        const RuleIssue(RuleSeverity.warning, RuleCode.multipleTwenty),
      );
    }
    if (discountType != null &&
        discountType != DiscountType.twenty &&
        exceedsBnpcWeeklyCap(
          usedThisWeekCentavos: usedBnpcThisWeekCentavos,
          newBnpcCentavos: bnpcPortionCentavos,
          capCentavos: bnpcCapCentavos,
        )) {
      issues.add(const RuleIssue(RuleSeverity.warning, RuleCode.bnpcCap));
    }
    return issues;
  }
}

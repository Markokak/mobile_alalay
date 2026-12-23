import '../../transactions/domain/discount_transaction.dart';

/// Discount rules the app needs. The server decides the rest (whether a
/// receipt needs review, the weekly 5% total).
abstract final class DiscountRules {
  /// The discount type the receipt shows, or null when it shows neither a
  /// 5% nor a 20% marker. Never assumes 20%.
  static DiscountType? classify({required bool has5, required bool has20}) {
    if (has5 && has20) return DiscountType.mixed;
    if (has5) return DiscountType.five;
    if (has20) return DiscountType.twenty;
    return null;
  }
}

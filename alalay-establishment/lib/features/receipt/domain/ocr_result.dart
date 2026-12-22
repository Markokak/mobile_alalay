/// Item categories the cashier can pick (backend `itemCategories`). Words
/// for each live in the language files.
enum ItemCategory {
  medicine,
  bnpc,
  food,
  general;

  static ItemCategory fromJson(Object? value) => ItemCategory.values.firstWhere(
    (c) => c.name == value,
    orElse: () => ItemCategory.general,
  );

  String toJson() => name;
}

/// Values read on the device from a receipt photo.
class OcrResult {
  const OcrResult({
    required this.purchaseCentavos,
    required this.discountCentavos,
    required this.categories,
    required this.has5,
    required this.has20,
    required this.confidence,
    this.purchaseEstimated = false,
    this.categoriesSuggested = false,
    this.receiptNumber,
    this.fivePercentDiscountCentavos = 0,
    this.twentyPercentLineCount = 0,
  });

  /// Purchase amount before the discount (sent as `totalCentavos`).
  final int purchaseCentavos;
  final int discountCentavos;

  /// True when the receipt printed no subtotal, so the purchase amount was
  /// worked out as amount due plus discount. The cashier should check it.
  final bool purchaseEstimated;

  final List<ItemCategory> categories;

  /// True when no item keyword matched and [categories] is the suggestion
  /// from the store's business type.
  final bool categoriesSuggested;

  /// The receipt shows a 5% (BNPC) discount.
  final bool has5;

  /// The receipt shows a 20% (SC / PWD) discount.
  final bool has20;

  /// 0..1, how much of the expected content was found.
  final double confidence;

  /// Only read when the duplicate receipt check is on.
  final String? receiptNumber;

  /// Part of [discountCentavos] printed on 5% lines, for the weekly BNPC cap.
  final int fivePercentDiscountCentavos;

  /// Number of separate 20% discount lines.
  final int twentyPercentLineCount;
}

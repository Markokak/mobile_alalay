/// Kinds of items on a receipt (backend `itemCategories`). Words for each
/// live in the language files.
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

/// What this phone read from one receipt photo. An amount that could not be
/// read is null: never 0 and never a guess.
class OcrResult {
  const OcrResult({
    this.purchaseCentavos,
    this.discountCentavos,
    this.has5 = false,
    this.has20 = false,
    this.categories = const [],
    this.categoriesSuggested = false,
    this.receiptNumber,
  });

  /// Purchase amount before the discount (sent as `totalCentavos`).
  final int? purchaseCentavos;
  final int? discountCentavos;

  /// The receipt shows a 5% (BNPC) discount.
  final bool has5;

  /// The receipt shows a 20% (SC / PWD) discount.
  final bool has20;

  final List<ItemCategory> categories;

  /// True when no item name was recognized and [categories] comes from the
  /// store's business type.
  final bool categoriesSuggested;

  /// Only read when the duplicate receipt check is on.
  final String? receiptNumber;
}

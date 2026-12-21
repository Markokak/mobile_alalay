enum ItemCategory {
  medicine,
  bnpc,
  food,
  general;

  String get label => switch (this) {
    ItemCategory.medicine => 'Medicine',
    ItemCategory.bnpc => 'Basic necessities (BNPC)',
    ItemCategory.food => 'Food',
    ItemCategory.general => 'General goods',
  };

  static ItemCategory fromJson(Object? value) => ItemCategory.values.firstWhere(
    (c) => c.name == value,
    orElse: () => ItemCategory.general,
  );

  String toJson() => name;
}

/// Values extracted on-device from a receipt photo.
class OcrResult {
  const OcrResult({
    required this.totalCentavos,
    required this.discountCentavos,
    required this.categories,
    required this.has5,
    required this.has20,
    required this.confidence,
    this.receiptNumber,
    this.fivePercentDiscountCentavos = 0,
    this.twentyPercentLineCount = 0,
  });

  final int totalCentavos;
  final int discountCentavos;
  final List<ItemCategory> categories;

  /// The receipt shows a 5% (BNPC) discount.
  final bool has5;

  /// The receipt shows a 20% (SC / PWD) discount.
  final bool has20;

  /// 0..1, how much of the expected content was found.
  final double confidence;

  /// Only captured when the duplicate receipt check is on.
  final String? receiptNumber;

  /// Part of [discountCentavos] printed on 5% lines, for the weekly BNPC cap.
  final int fivePercentDiscountCentavos;

  /// Number of separate 20% discount lines, for the single-discount rule.
  final int twentyPercentLineCount;
}

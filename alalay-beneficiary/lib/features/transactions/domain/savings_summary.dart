import 'beneficiary_transaction.dart';

/// Discount and number of transactions for one discount type.
class DiscountTotal {
  const DiscountTotal({
    required this.discountCentavos,
    required this.transactionCount,
  });

  static const zero = DiscountTotal(discountCentavos: 0, transactionCount: 0);

  final int discountCentavos;
  final int transactionCount;

  factory DiscountTotal.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return zero;
    return DiscountTotal(
      discountCentavos: (json['discountCentavos'] as num?)?.toInt() ?? 0,
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'discountCentavos': discountCentavos,
    'transactionCount': transactionCount,
  };
}

/// `GET /beneficiary/savings-summary?from&to`: the signed-in cardholder's
/// total discount, number of transactions, and both per discount type.
/// Receipts whose amounts are not confirmed yet are only in
/// [withoutAmountCount].
class SavingsSummary {
  const SavingsSummary({
    required this.totalDiscountCentavos,
    required this.transactionCount,
    required this.byDiscountType,
    this.withoutAmountCount = 0,
  });

  final int totalDiscountCentavos;
  final int transactionCount;
  final Map<DiscountType, DiscountTotal> byDiscountType;

  /// Receipts left out of the totals until staff have checked them.
  final int withoutAmountCount;

  DiscountTotal forType(DiscountType type) =>
      byDiscountType[type] ?? DiscountTotal.zero;

  /// The total for one discount type, or for all when [type] is null.
  DiscountTotal totalFor(DiscountType? type) => type == null
      ? DiscountTotal(
          discountCentavos: totalDiscountCentavos,
          transactionCount: transactionCount,
        )
      : forType(type);

  factory SavingsSummary.fromJson(Map<String, dynamic> json) {
    final byType = json['byDiscountType'];
    return SavingsSummary(
      totalDiscountCentavos: (json['totalDiscountCentavos'] as num).toInt(),
      transactionCount: (json['transactionCount'] as num).toInt(),
      withoutAmountCount: (json['withoutAmountCount'] as num?)?.toInt() ?? 0,
      byDiscountType: {
        for (final type in DiscountType.values)
          type: DiscountTotal.fromJson(
            byType is Map<String, dynamic> ? byType[type.name] : null,
          ),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'totalDiscountCentavos': totalDiscountCentavos,
    'transactionCount': transactionCount,
    'withoutAmountCount': withoutAmountCount,
    'byDiscountType': {
      for (final entry in byDiscountType.entries)
        entry.key.name: entry.value.toJson(),
    },
  };
}

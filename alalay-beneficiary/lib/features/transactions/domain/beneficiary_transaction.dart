import '../../profile/domain/card_type.dart';

enum DiscountType {
  twenty,
  five,
  mixed;

  String get label => switch (this) {
    DiscountType.twenty => '20% SC/PWD discount',
    DiscountType.five => '5% BNPC discount',
    DiscountType.mixed => '20% and 5% on one receipt',
  };

  static DiscountType fromJson(Object? value) => DiscountType.values.firstWhere(
    (t) => t.name == value,
    orElse: () => throw FormatException('Unknown discount type: $value'),
  );
}

enum ReceiptStatus {
  ok,
  needsReview;

  String get label => switch (this) {
    ReceiptStatus.ok => 'Recorded',
    ReceiptStatus.needsReview => 'Under review',
  };

  static ReceiptStatus fromJson(Object? value) =>
      value == 'needsReview' ? ReceiptStatus.needsReview : ReceiptStatus.ok;
}

/// `establishment` in a beneficiary transaction.
class TransactionEstablishment {
  const TransactionEstablishment({
    required this.name,
    required this.branch,
    required this.businessType,
  });

  final String name;
  final String branch;

  /// `pharmacy`, `grocery`, `restaurant` or `other`.
  final String businessType;

  String get businessTypeLabel => switch (businessType) {
    'pharmacy' => 'Pharmacy',
    'grocery' => 'Grocery',
    'restaurant' => 'Restaurant',
    _ => 'Store',
  };

  factory TransactionEstablishment.fromJson(Map<String, dynamic> json) =>
      TransactionEstablishment(
        name: (json['name'] as String?) ?? '',
        branch: (json['branch'] as String?) ?? '',
        businessType: (json['businessType'] as String?) ?? 'other',
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'branch': branch,
    'businessType': businessType,
  };
}

/// One item of `GET /beneficiary/transactions`. The API leaves out the
/// cashier name and review flags for cardholders.
class BeneficiaryTransaction {
  const BeneficiaryTransaction({
    required this.id,
    required this.reference,
    required this.createdAt,
    required this.cardType,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.receiptStatus,
    this.establishment,
  });

  final String id;
  final String reference;

  /// UTC instant.
  final DateTime createdAt;
  final CardType cardType;
  final TransactionEstablishment? establishment;
  final int totalCentavos;
  final int discountCentavos;
  final DiscountType discountType;
  final List<String> itemCategories;
  final ReceiptStatus receiptStatus;

  /// What was paid after the discount.
  int get paidCentavos => totalCentavos - discountCentavos;

  factory BeneficiaryTransaction.fromJson(Map<String, dynamic> json) =>
      BeneficiaryTransaction(
        id: json['id'].toString(),
        reference: json['reference'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
        cardType: CardType.fromJson(json['cardType']),
        establishment: json['establishment'] is Map<String, dynamic>
            ? TransactionEstablishment.fromJson(
                json['establishment'] as Map<String, dynamic>,
              )
            : null,
        totalCentavos: (json['totalCentavos'] as num).toInt(),
        discountCentavos: (json['discountCentavos'] as num).toInt(),
        discountType: DiscountType.fromJson(json['discountType']),
        itemCategories: (json['itemCategories'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        receiptStatus: ReceiptStatus.fromJson(json['receiptStatus']),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'reference': reference,
    'createdAt': createdAt.toIso8601String(),
    'cardType': cardType.toJson(),
    'establishment': establishment?.toJson(),
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType.name,
    'itemCategories': itemCategories,
    'receiptStatus': receiptStatus.name,
  };
}

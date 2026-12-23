import '../../establishments/domain/business_type.dart';
import '../../profile/domain/card_type.dart';

/// `discountType`: the 20% SC/PWD discount, the 5% BNPC discount, or both on
/// one receipt. Labels are in the language files.
enum DiscountType {
  twenty,
  five,
  mixed;

  /// Null when the type is not known yet.
  static DiscountType? fromJson(Object? value) =>
      DiscountType.values.where((t) => t.name == value).firstOrNull;

  String toJson() => name;
}

enum ReceiptStatus {
  ok,
  needsReview;

  static ReceiptStatus fromJson(Object? value) =>
      value == 'needsReview' ? ReceiptStatus.needsReview : ReceiptStatus.ok;

  String toJson() => name;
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
  final BusinessType businessType;

  /// Name and branch identify a store in the history (the API sends no id).
  String get key => '$name\u0000$branch';

  factory TransactionEstablishment.fromJson(Map<String, dynamic> json) =>
      TransactionEstablishment(
        name: (json['name'] as String?) ?? '',
        branch: (json['branch'] as String?) ?? '',
        businessType: BusinessType.fromJson(json['businessType']),
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'branch': branch,
    'businessType': businessType.toJson(),
  };
}

/// One item of `GET /beneficiary/transactions`. The API leaves out the
/// cashier name, the receipt number and the reasons for a review.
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

  /// Null while staff still have to read the amounts from the receipt photo.
  /// The app then says so; it never shows ₱0.00 for them.
  final int? totalCentavos;
  final int? discountCentavos;
  final DiscountType? discountType;
  final List<String> itemCategories;
  final ReceiptStatus receiptStatus;

  bool get underReview => receiptStatus == ReceiptStatus.needsReview;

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
        totalCentavos: (json['totalCentavos'] as num?)?.toInt(),
        discountCentavos: (json['discountCentavos'] as num?)?.toInt(),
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
    'discountType': discountType?.toJson(),
    'itemCategories': itemCategories,
    'receiptStatus': receiptStatus.toJson(),
  };
}

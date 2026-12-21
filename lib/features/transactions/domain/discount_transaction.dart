import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';

enum DiscountType {
  twenty,
  five,
  mixed;

  String get label => switch (this) {
    DiscountType.twenty => '20%',
    DiscountType.five => '5%',
    DiscountType.mixed => 'Mixed (5% and 20%)',
  };

  static DiscountType fromJson(Object? v) => DiscountType.values.firstWhere(
    (t) => t.name == v,
    orElse: () => DiscountType.twenty,
  );

  String toJson() => name;
}

enum ReceiptStatus {
  ok,
  needsReview;

  String get label => switch (this) {
    ReceiptStatus.ok => 'Recorded',
    ReceiptStatus.needsReview => 'Needs review',
  };

  static ReceiptStatus fromJson(Object? v) =>
      v == 'needsReview' || v == 'needs_review'
      ? ReceiptStatus.needsReview
      : ReceiptStatus.ok;

  String toJson() => name;
}

/// Flags set by the server on a transaction.
abstract final class TransactionFlags {
  /// The 5% discount went past the cardholder's weekly BNPC cap.
  static const overBnpcWeeklyCap = 'overBnpcWeeklyCap';
}

/// A recorded discount transaction as stored and listed.
class DiscountTransaction {
  const DiscountTransaction({
    required this.reference,
    required this.cardholderId,
    required this.cardType,
    required this.establishmentId,
    required this.cashierName,
    required this.createdAt,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.receiptStatus,
    required this.cashierCorrected,
    required this.flags,
    this.cardholderName,
    this.receiptImagePath,
  });

  final String reference;

  /// Masked ID number. The raw number is never stored on the device.
  final String cardholderId;
  final CardType cardType;
  final String establishmentId;
  final String cashierName;
  final DateTime createdAt;
  final int totalCentavos;
  final int discountCentavos;
  final DiscountType discountType;
  final List<ItemCategory> itemCategories;
  final ReceiptStatus receiptStatus;
  final bool cashierCorrected;
  final List<String> flags;
  final String? cardholderName;

  /// Local file path or server URL of the receipt photo, if kept.
  final String? receiptImagePath;

  DiscountTransaction copyWith({
    int? totalCentavos,
    int? discountCentavos,
    String? receiptImagePath,
    bool? cashierCorrected,
  }) => DiscountTransaction(
    reference: reference,
    cardholderId: cardholderId,
    cardType: cardType,
    establishmentId: establishmentId,
    cashierName: cashierName,
    createdAt: createdAt,
    totalCentavos: totalCentavos ?? this.totalCentavos,
    discountCentavos: discountCentavos ?? this.discountCentavos,
    discountType: discountType,
    itemCategories: itemCategories,
    receiptStatus: receiptStatus,
    cashierCorrected: cashierCorrected ?? this.cashierCorrected,
    flags: flags,
    cardholderName: cardholderName,
    receiptImagePath: receiptImagePath ?? this.receiptImagePath,
  );

  factory DiscountTransaction.fromJson(Map<String, dynamic> json) =>
      DiscountTransaction(
        reference: json['reference'] as String,
        // Server: `cardholderIdNumberMasked`. Local cache: `cardholderId`.
        // Both are masked.
        cardholderId:
            (json['cardholderId'] ?? json['cardholderIdNumberMasked'] ?? '—')
                as String,
        cardType: CardType.fromJson(json['cardType']),
        establishmentId: json['establishmentId'].toString(),
        cashierName: (json['cashierName'] as String?) ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        totalCentavos: (json['totalCentavos'] as num).toInt(),
        discountCentavos: (json['discountCentavos'] as num).toInt(),
        discountType: DiscountType.fromJson(json['discountType']),
        itemCategories: (json['itemCategories'] as List? ?? const [])
            .map(ItemCategory.fromJson)
            .toList(growable: false),
        receiptStatus: ReceiptStatus.fromJson(json['receiptStatus']),
        cashierCorrected: json['cashierCorrected'] as bool? ?? false,
        flags: (json['flags'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        cardholderName: json['cardholderName'] as String?,
        receiptImagePath:
            (json['receiptImagePath'] ?? json['receiptImageUrl']) as String?,
      );

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'cardholderId': cardholderId,
    'cardType': cardType.toJson(),
    'establishmentId': establishmentId,
    'cashierName': cashierName,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'cashierCorrected': cashierCorrected,
    'flags': flags,
    'cardholderName': cardholderName,
    'receiptImagePath': receiptImagePath,
  };
}

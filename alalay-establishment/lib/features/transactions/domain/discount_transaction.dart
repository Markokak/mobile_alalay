import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';

/// 20% (Senior Citizen or PWD), 5% (BNPC) or both on one receipt. Words for
/// each live in the language files.
enum DiscountType {
  twenty,
  five,
  mixed;

  /// Null for a type that is not known (or that this app does not know).
  static DiscountType? fromJson(Object? v) =>
      DiscountType.values.where((t) => t.name == v).firstOrNull;

  String toJson() => name;
}

enum ReceiptStatus {
  ok,
  needsReview;

  static ReceiptStatus fromJson(Object? v) =>
      v == 'needsReview' || v == 'needs_review'
      ? ReceiptStatus.needsReview
      : ReceiptStatus.ok;

  String toJson() => name;
}

/// Why staff must check a receipt before its values count.
enum ReviewReason {
  /// Both 5% and 20% on one receipt. The server adds this one itself.
  mixed,

  /// The photo was still unclear after a rescan.
  unclear,

  /// The values read were still wrong after a rescan.
  wrongValues;

  static List<ReviewReason> listFromJson(Object? json) => [
    if (json is List)
      for (final reason in ReviewReason.values)
        if (json.contains(reason.name)) reason,
  ];

  String toJson() => name;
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
    required this.reviewReasons,
    this.cardholderName,
    this.receiptImageUrl,
    this.receiptNumber,
  });

  final String reference;

  /// Masked ID number. The raw number is never stored on the device.
  final String cardholderId;
  final CardType cardType;
  final String establishmentId;
  final String cashierName;

  /// When the server recorded it (UTC). Shown in Manila time.
  final DateTime createdAt;

  /// Purchase amount before the discount (`totalCentavos` in the API). Null
  /// while the receipt waits for review and the amount is not known.
  final int? totalCentavos;

  /// Null while the receipt waits for review and the amount is not known.
  /// Totals leave such a record out.
  final int? discountCentavos;
  final DiscountType? discountType;
  final List<ItemCategory> itemCategories;
  final ReceiptStatus receiptStatus;

  /// Empty for a record that needs no review.
  final List<ReviewReason> reviewReasons;
  final String? cardholderName;

  /// API path of the receipt photo. Null only for records from before the
  /// photo was required.
  final String? receiptImageUrl;

  /// Official receipt (OR) number. The server sends one only when its
  /// duplicate receipt check is on.
  final String? receiptNumber;

  bool get hasReceiptImage =>
      receiptImageUrl != null && receiptImageUrl!.isNotEmpty;

  bool get needsReview => receiptStatus == ReceiptStatus.needsReview;

  DiscountTransaction withCardholderId(String masked) => DiscountTransaction(
    reference: reference,
    cardholderId: masked,
    cardType: cardType,
    establishmentId: establishmentId,
    cashierName: cashierName,
    createdAt: createdAt,
    totalCentavos: totalCentavos,
    discountCentavos: discountCentavos,
    discountType: discountType,
    itemCategories: itemCategories,
    receiptStatus: receiptStatus,
    reviewReasons: reviewReasons,
    cardholderName: cardholderName,
    receiptImageUrl: receiptImageUrl,
    receiptNumber: receiptNumber,
  );

  factory DiscountTransaction.fromJson(Map<String, dynamic> json) {
    final receiptNumber = json['receiptNumber'];
    return DiscountTransaction(
      reference: json['reference'] as String,
      // Server: `cardholderIdNumberMasked`. Local cache: `cardholderId`.
      // Both are masked.
      cardholderId:
          (json['cardholderId'] ?? json['cardholderIdNumberMasked'] ?? '—')
              as String,
      cardType: CardType.fromJson(json['cardType']),
      establishmentId: json['establishmentId'].toString(),
      cashierName: (json['cashierName'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      totalCentavos: (json['totalCentavos'] as num?)?.toInt(),
      discountCentavos: (json['discountCentavos'] as num?)?.toInt(),
      discountType: DiscountType.fromJson(json['discountType']),
      itemCategories: (json['itemCategories'] as List? ?? const [])
          .map(ItemCategory.fromJson)
          .toSet()
          .toList(growable: false),
      receiptStatus: ReceiptStatus.fromJson(json['receiptStatus']),
      reviewReasons: ReviewReason.listFromJson(json['reviewReasons']),
      cardholderName: json['cardholderName'] as String?,
      receiptImageUrl: json['receiptImageUrl'] as String?,
      receiptNumber: receiptNumber is String && receiptNumber.trim().isNotEmpty
          ? receiptNumber.trim()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'cardholderId': cardholderId,
    'cardType': cardType.toJson(),
    'establishmentId': establishmentId,
    'cashierName': cashierName,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType?.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'reviewReasons': reviewReasons.map((r) => r.toJson()).toList(),
    'cardholderName': cardholderName,
    'receiptImageUrl': receiptImageUrl,
    'receiptNumber': receiptNumber,
  };
}

/// The discounts of a list added up. Receipts whose discount is not known
/// yet are left out and counted in [withoutAmount].
class DiscountTotal {
  DiscountTotal(Iterable<DiscountTransaction> items)
    : centavos = items.fold(0, (sum, t) => sum + (t.discountCentavos ?? 0)),
      withoutAmount = items.where((t) => t.discountCentavos == null).length;

  final int centavos;
  final int withoutAmount;
}

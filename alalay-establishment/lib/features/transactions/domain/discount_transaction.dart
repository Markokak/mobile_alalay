import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';

/// 20% (Senior Citizen or PWD), 5% (BNPC) or both on one receipt. Words for
/// each live in the language files.
enum DiscountType {
  twenty,
  five,
  mixed;

  static DiscountType fromJson(Object? v) => DiscountType.values.firstWhere(
    (t) => t.name == v,
    orElse: () => DiscountType.twenty,
  );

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

/// Flags the server sets on a transaction. They are information for the
/// cashier and the review team; they never block saving.
abstract final class TransactionFlags {
  /// The 5% discount went past the cardholder's weekly BNPC cap.
  static const overBnpcWeeklyCap = 'overBnpcWeeklyCap';

  /// The card was used more often than usual in a short time.
  static const unusualFrequency = 'unusualFrequency';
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

  /// Purchase amount before the discount (`totalCentavos` in the API).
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

  /// Official receipt (OR) number. The server sends one only when its
  /// duplicate receipt check is on.
  final String? receiptNumber;

  bool get hasReceiptImage =>
      receiptImagePath != null && receiptImagePath!.isNotEmpty;

  /// True for a photo the API serves (`/v1/transactions/:ref/receipt-image`
  /// or a full URL); false for a file kept on this phone.
  static bool isServerImagePath(String path) =>
      path.startsWith('http') || path.contains('/transactions/');

  bool get needsReview => receiptStatus == ReceiptStatus.needsReview;

  DiscountTransaction copyWith({
    String? receiptImagePath,
    String? cardholderId,
  }) => DiscountTransaction(
    reference: reference,
    cardholderId: cardholderId ?? this.cardholderId,
    cardType: cardType,
    establishmentId: establishmentId,
    cashierName: cashierName,
    createdAt: createdAt,
    totalCentavos: totalCentavos,
    discountCentavos: discountCentavos,
    discountType: discountType,
    itemCategories: itemCategories,
    receiptStatus: receiptStatus,
    cashierCorrected: cashierCorrected,
    flags: flags,
    cardholderName: cardholderName,
    receiptImagePath: receiptImagePath ?? this.receiptImagePath,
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
      totalCentavos: (json['totalCentavos'] as num).toInt(),
      discountCentavos: (json['discountCentavos'] as num).toInt(),
      discountType: DiscountType.fromJson(json['discountType']),
      itemCategories: (json['itemCategories'] as List? ?? const [])
          .map(ItemCategory.fromJson)
          .toSet()
          .toList(growable: false),
      receiptStatus: ReceiptStatus.fromJson(json['receiptStatus']),
      cashierCorrected: json['cashierCorrected'] as bool? ?? false,
      flags: (json['flags'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      cardholderName: json['cardholderName'] as String?,
      receiptImagePath:
          (json['receiptImagePath'] ?? json['receiptImageUrl']) as String?,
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
    'discountType': discountType.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'cashierCorrected': cashierCorrected,
    'flags': flags,
    'cardholderName': cardholderName,
    'receiptImagePath': receiptImagePath,
    'receiptNumber': receiptNumber,
  };
}

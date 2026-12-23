import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';
import 'discount_transaction.dart';

/// Values for a new transaction. Holds the raw ID number in memory only for
/// the duration of the save request.
class NewTransaction {
  const NewTransaction({
    required this.cardholder,
    required this.establishmentId,
    required this.cashierName,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.reviewReasons,
    required this.clientRequestId,
    required this.receiptImagePath,
    this.receiptNumber,
  });

  final Cardholder cardholder;
  final String establishmentId;

  /// As typed by the cashier on duty.
  final String cashierName;

  /// Null when it could not be read from the photo. The server accepts empty
  /// values only for a receipt that needs review.
  final int? totalCentavos;
  final int? discountCentavos;
  final DiscountType? discountType;
  final List<ItemCategory> itemCategories;

  /// Why staff must check the receipt. Empty when the cashier found the
  /// values right. The server adds [ReviewReason.mixed] itself.
  final List<ReviewReason> reviewReasons;
  final String? receiptNumber;

  /// One per receipt (a UUID). The same value is sent again when the
  /// cashier retries after a lost connection; the server then answers with
  /// the record it already saved instead of saving a second one.
  final String clientRequestId;

  /// The receipt photo, sent in the same request. The server saves nothing
  /// without it. Null only when an earlier save is finished and its photo is
  /// no longer on this phone: the server may already have the record.
  final String? receiptImagePath;

  /// The `data` field of `POST /transactions`. The server re-checks the card
  /// and sets the reference, card type and receipt status. `totalCentavos` is
  /// the purchase amount before the discount.
  Map<String, dynamic> toRequestJson() => {
    'idNumber': cardholder.idNumber,
    'cashierName': cashierName,
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType?.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'reviewReasons': reviewReasons.map((r) => r.toJson()).toList(),
    'receiptNumber': ?receiptNumber,
    'clientRequestId': clientRequestId,
  };
}

import '../../../core/config/app_config.dart';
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
    required this.receiptStatus,
    required this.cashierCorrected,
    required this.clientRequestId,
    this.receiptNumber,
    this.receiptImagePath,
  });

  final Cardholder cardholder;
  final String establishmentId;
  final String cashierName;
  final int totalCentavos;
  final int discountCentavos;
  final DiscountType discountType;
  final List<ItemCategory> itemCategories;
  final ReceiptStatus receiptStatus;
  final bool cashierCorrected;
  final String? receiptNumber;

  /// One per receipt (a UUID). The same value is sent again when the
  /// cashier retries after a lost connection; the server then answers with
  /// the record it already saved instead of saving a second one.
  final String clientRequestId;

  /// Uploaded after the save only when [AppConfig.storeReceiptImage] is true.
  final String? receiptImagePath;

  /// Body of `POST /transactions`. The server re-checks the card, sets the
  /// reference, card type and flags, and can only raise `needsReview`.
  /// `totalCentavos` is the purchase amount before the discount.
  Map<String, dynamic> toRequestJson() => {
    'idNumber': cardholder.idNumber,
    'cashierName': cashierName,
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'cashierCorrected': cashierCorrected,
    'receiptNumber': ?receiptNumber,
    'clientRequestId': clientRequestId,
  };
}

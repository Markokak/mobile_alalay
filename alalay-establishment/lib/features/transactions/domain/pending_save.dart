import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';
import 'discount_transaction.dart';
import 'new_transaction.dart';

/// A save that was sent but not confirmed: no answer came back, so the
/// server may or may not have recorded it. It is kept on the phone with its
/// [clientRequestId], so finishing it later never makes a second record.
///
/// The ID number is not in here. [cardKey] only tells whether a card that is
/// checked again is the same card; the number itself comes from that check.
class PendingSave {
  const PendingSave({
    required this.clientRequestId,
    required this.establishmentId,
    required this.cardKey,
    required this.startedAt,
    required this.cashierName,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.reviewReasons,
    this.receiptNumber,
    this.photoPath,
    this.photoCopied = false,
  });

  factory PendingSave.fromDraft(
    NewTransaction draft, {
    required String cardKey,
    required DateTime startedAt,
  }) => PendingSave(
    clientRequestId: draft.clientRequestId,
    establishmentId: draft.establishmentId,
    cardKey: cardKey,
    startedAt: startedAt.toUtc(),
    cashierName: draft.cashierName,
    totalCentavos: draft.totalCentavos,
    discountCentavos: draft.discountCentavos,
    discountType: draft.discountType,
    itemCategories: draft.itemCategories,
    reviewReasons: draft.reviewReasons,
    receiptNumber: draft.receiptNumber,
    photoPath: draft.receiptImagePath,
  );

  final String clientRequestId;
  final String establishmentId;

  /// Keyed fingerprint of the ID number (see `PendingSaveStore`).
  final String cardKey;

  /// When the cashier first tapped Save (UTC).
  final DateTime startedAt;
  final String cashierName;

  /// As they were sent: null for a value that could not be read.
  final int? totalCentavos;
  final int? discountCentavos;
  final DiscountType? discountType;
  final List<ItemCategory> itemCategories;
  final List<ReviewReason> reviewReasons;
  final String? receiptNumber;

  /// The receipt photo: the camera's temporary file, or the copy in app
  /// storage when [photoCopied] is true.
  final String? photoPath;
  final bool photoCopied;

  /// The cashier reported the values as wrong, so they are not shown.
  bool get valuesWrong => reviewReasons.contains(ReviewReason.wrongValues);

  /// The same save again, for the same card: same values, same
  /// [clientRequestId].
  NewTransaction toDraft(Cardholder cardholder) => NewTransaction(
    cardholder: cardholder,
    establishmentId: establishmentId,
    cashierName: cashierName,
    totalCentavos: totalCentavos,
    discountCentavos: discountCentavos,
    discountType: discountType,
    itemCategories: itemCategories,
    reviewReasons: reviewReasons,
    clientRequestId: clientRequestId,
    receiptNumber: receiptNumber,
    receiptImagePath: photoPath,
  );

  PendingSave copyWith({
    DateTime? startedAt,
    String? photoPath,
    bool? photoCopied,
  }) => PendingSave(
    clientRequestId: clientRequestId,
    establishmentId: establishmentId,
    cardKey: cardKey,
    startedAt: startedAt ?? this.startedAt,
    cashierName: cashierName,
    totalCentavos: totalCentavos,
    discountCentavos: discountCentavos,
    discountType: discountType,
    itemCategories: itemCategories,
    reviewReasons: reviewReasons,
    receiptNumber: receiptNumber,
    photoPath: photoPath ?? this.photoPath,
    photoCopied: photoCopied ?? this.photoCopied,
  );

  /// Throws on anything unexpected: a damaged entry must not be sent with
  /// guessed values.
  factory PendingSave.fromJson(Map<String, dynamic> json) => PendingSave(
    clientRequestId: json['clientRequestId'] as String,
    establishmentId: json['establishmentId'] as String,
    cardKey: json['cardKey'] as String,
    startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
    cashierName: json['cashierName'] as String,
    totalCentavos: json['totalCentavos'] as int?,
    discountCentavos: json['discountCentavos'] as int?,
    discountType: switch (json['discountType']) {
      null => null,
      final Object name => DiscountType.values.byName(name as String),
    },
    itemCategories: [
      for (final c in json['itemCategories'] as List)
        ItemCategory.values.byName(c as String),
    ],
    reviewReasons: [
      for (final r in json['reviewReasons'] as List)
        ReviewReason.values.byName(r as String),
    ],
    receiptNumber: json['receiptNumber'] as String?,
    photoPath: json['photoPath'] as String?,
    photoCopied: json['photoCopied'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'clientRequestId': clientRequestId,
    'establishmentId': establishmentId,
    'cardKey': cardKey,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'cashierName': cashierName,
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType?.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'reviewReasons': reviewReasons.map((r) => r.toJson()).toList(),
    'receiptNumber': ?receiptNumber,
    'photoPath': ?photoPath,
    'photoCopied': photoCopied,
  };
}

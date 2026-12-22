import '../../../core/utils/manila_time.dart';

/// Senior Citizen or PWD. Words for it live in the language files
/// (`AppLabels.cardType`).
enum CardType {
  sc,
  pwd;

  static CardType fromJson(Object? value) {
    final v = value?.toString().toLowerCase();
    return switch (v) {
      'pwd' => CardType.pwd,
      'sc' || 'senior' || 'senior_citizen' => CardType.sc,
      _ => throw FormatException('Unknown card type: $value'),
    };
  }

  /// The card type printed in an ID number's prefix (`SC-` or `PWD-`), or
  /// null when the number has neither.
  static CardType? fromIdNumber(String? idNumber) {
    final id = idNumber?.trim().toUpperCase() ?? '';
    if (id.startsWith('SC-')) return CardType.sc;
    if (id.startsWith('PWD-')) return CardType.pwd;
    return null;
  }

  String toJson() => name;
}

enum CardStatus {
  active,
  inactive;

  static CardStatus fromJson(Object? value) =>
      value?.toString().toLowerCase() == 'active'
      ? CardStatus.active
      : CardStatus.inactive;

  String toJson() => name;
}

/// Registry record returned by `GET /cards/verify/:idNumber` for a valid
/// card. Holds the barangay only, never the full address.
class Cardholder {
  const Cardholder({
    required this.idNumber,
    required this.cardType,
    required this.barangay,
    required this.status,
    this.displayName,
    this.expiryDate,
    this.currentWeekBnpcDiscountCentavos = 0,
    this.bnpcWeeklyCapCentavos,
  });

  /// Raw ID number. Kept in memory only for the verification and save
  /// requests; never persisted or shown unmasked.
  final String idNumber;
  final CardType cardType;
  final String barangay;
  final CardStatus status;
  final String? displayName;

  /// Last day the card is valid (a Manila calendar date), or null when the
  /// card has no expiry.
  final DateTime? expiryDate;

  /// BNPC discount already used by this cardholder in the current week.
  final int currentWeekBnpcDiscountCentavos;

  /// The weekly BNPC cap the server applies, when it sent one.
  final int? bnpcWeeklyCapCentavos;

  factory Cardholder.fromJson(Map<String, dynamic> json) => Cardholder(
    idNumber: json['idNumber'] as String,
    cardType: CardType.fromJson(json['cardType']),
    barangay: (json['barangay'] as String?) ?? '',
    status: CardStatus.fromJson(json['status']),
    displayName: json['displayName'] as String?,
    expiryDate: ManilaTime.parseDateOnly(json['expiryDate']),
    currentWeekBnpcDiscountCentavos:
        (json['currentWeekBnpcDiscountCentavos'] as num?)?.toInt() ?? 0,
    bnpcWeeklyCapCentavos: (json['bnpcWeeklyCapCentavos'] as num?)?.toInt(),
  );
}

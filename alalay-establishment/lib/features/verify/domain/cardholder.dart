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

/// What the cashier needs to confirm a valid card, from
/// `GET /cards/verify/:idNumber`. The rest of the answer (barangay, weekly
/// BNPC use) is not kept.
class Cardholder {
  const Cardholder({
    required this.idNumber,
    required this.cardType,
    required this.status,
    this.displayName,
    this.expiryDate,
  });

  /// Raw ID number. Kept in memory only for the verification and save
  /// requests; never persisted or shown unmasked.
  final String idNumber;
  final CardType cardType;
  final CardStatus status;
  final String? displayName;

  /// Last day the card is valid (a Manila calendar date), or null when the
  /// card has no expiry.
  final DateTime? expiryDate;

  factory Cardholder.fromJson(Map<String, dynamic> json) => Cardholder(
    idNumber: json['idNumber'] as String,
    cardType: CardType.fromJson(json['cardType']),
    status: CardStatus.fromJson(json['status']),
    displayName: json['displayName'] as String?,
    expiryDate: ManilaTime.parseDateOnly(json['expiryDate']),
  );
}

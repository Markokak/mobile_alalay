enum CardType {
  sc,
  pwd;

  String get label => switch (this) {
    CardType.sc => 'Senior Citizen',
    CardType.pwd => 'PWD',
  };

  static CardType fromJson(Object? value) {
    final v = value?.toString().toLowerCase();
    return switch (v) {
      'pwd' => CardType.pwd,
      'sc' || 'senior' || 'senior_citizen' => CardType.sc,
      _ => throw FormatException('Unknown card type: $value'),
    };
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

/// Registry record returned by `GET /cards/verify/:idNumber`.
/// Holds the barangay only, never the full address.
class Cardholder {
  const Cardholder({
    required this.idNumber,
    required this.cardType,
    required this.barangay,
    required this.status,
    this.displayName,
    this.currentWeekBnpcDiscountCentavos = 0,
  });

  /// Raw ID number. Kept in memory only for the verification and save
  /// requests; never persisted or shown unmasked.
  final String idNumber;
  final CardType cardType;
  final String barangay;
  final CardStatus status;
  final String? displayName;

  /// BNPC discount already used by this cardholder in the current week.
  final int currentWeekBnpcDiscountCentavos;

  factory Cardholder.fromJson(Map<String, dynamic> json) => Cardholder(
    idNumber: json['idNumber'] as String,
    cardType: CardType.fromJson(json['cardType']),
    barangay: (json['barangay'] as String?) ?? '',
    status: CardStatus.fromJson(json['status']),
    displayName: json['displayName'] as String?,
    currentWeekBnpcDiscountCentavos:
        (json['currentWeekBnpcDiscountCentavos'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'idNumber': idNumber,
    'cardType': cardType.toJson(),
    'barangay': barangay,
    'status': status.toJson(),
    'displayName': displayName,
    'currentWeekBnpcDiscountCentavos': currentWeekBnpcDiscountCentavos,
  };
}

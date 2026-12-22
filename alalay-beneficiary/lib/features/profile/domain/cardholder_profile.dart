import '../../../core/utils/id_masker.dart';
import 'bnpc_week.dart';
import 'card_type.dart';

enum CardStatus {
  active,
  inactive;

  String get label => switch (this) {
    CardStatus.active => 'Active',
    CardStatus.inactive => 'Inactive',
  };

  static CardStatus fromJson(Object? value) =>
      value == 'active' ? CardStatus.active : CardStatus.inactive;

  String toJson() => name;
}

/// The signed-in cardholder (`cardholder` in the profile and login answers).
/// Holds the masked ID and the barangay only; the API never sends the raw ID
/// or an address here.
class CardholderProfile {
  const CardholderProfile({
    required this.idNumberMasked,
    required this.cardType,
    required this.displayName,
    required this.barangay,
    required this.status,
    required this.bnpcWeek,
    this.claimedAt,
  });

  final String idNumberMasked;
  final CardType cardType;
  final String displayName;
  final String barangay;
  final CardStatus status;

  /// When the account was activated.
  final DateTime? claimedAt;
  final BnpcWeek? bnpcWeek;

  /// Up to two initials for the avatar (the registry holds no photo).
  String get initials {
    final words = displayName
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && w.toUpperCase() != 'SAMPLE')
        .toList();
    if (words.isEmpty) return '?';
    final first = words.first[0];
    final last = words.length > 1 ? words.last[0] : '';
    return (first + last).toUpperCase();
  }

  factory CardholderProfile.fromJson(Map<String, dynamic> json) =>
      CardholderProfile(
        // Masked by the server; masked again here in case it ever is not.
        idNumberMasked: IdMasker.ensureMasked(
          json['idNumberMasked'] as String?,
        ),
        cardType: CardType.fromJson(json['cardType']),
        displayName: (json['displayName'] as String?) ?? '',
        barangay: (json['barangay'] as String?) ?? '',
        status: CardStatus.fromJson(json['status']),
        claimedAt: DateTime.tryParse(json['claimedAt'] as String? ?? '')
            ?.toUtc(),
        bnpcWeek: json['bnpcWeek'] is Map<String, dynamic>
            ? BnpcWeek.fromJson(json['bnpcWeek'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
    'idNumberMasked': idNumberMasked,
    'cardType': cardType.toJson(),
    'displayName': displayName,
    'barangay': barangay,
    'status': status.toJson(),
    'claimedAt': claimedAt?.toIso8601String(),
    'bnpcWeek': bnpcWeek?.toJson(),
  };
}

/// `GET /beneficiary/profile`.
class ProfileResponse {
  const ProfileResponse({required this.role, required this.cardholder});

  /// `cardholder`, or `companion` (reserved; read-only).
  final String role;
  final CardholderProfile cardholder;

  factory ProfileResponse.fromJson(Map<String, dynamic> json) =>
      ProfileResponse(
        role: (json['role'] as String?) ?? 'cardholder',
        cardholder: CardholderProfile.fromJson(
          json['cardholder'] as Map<String, dynamic>,
        ),
      );
}

import '../../../core/utils/id_masker.dart';
import '../../../core/utils/manila_time.dart';
import 'bnpc_week.dart';
import 'card_type.dart';

/// `status` in the registry. There is no "pending" state.
enum CardStatus {
  active,
  inactive,
  revoked;

  /// A value this version does not know counts as inactive, never as valid.
  static CardStatus fromJson(Object? value) => CardStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => CardStatus.inactive,
  );

  String toJson() => name;
}

/// What the app shows about the card, checked in the same order as on the
/// server: revoked, inactive, then expired.
enum CardState { valid, expired, inactive, revoked }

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
    this.expiryDate,
    this.expiredOnServer = false,
    this.claimedAt,
  });

  final String idNumberMasked;
  final CardType cardType;
  final String displayName;
  final String barangay;
  final CardStatus status;

  /// Last day the card is valid, a Manila calendar date (date-only UTC
  /// value). Null means the card has no expiry.
  final DateTime? expiryDate;

  /// `expired` as the server computed it when the profile was loaded.
  final bool expiredOnServer;

  /// When the account was activated.
  final DateTime? claimedAt;
  final BnpcWeek? bnpcWeek;

  /// A card is valid through the end of its expiry date in Asia/Manila. The
  /// date is checked again here so a cached profile turns expired on time
  /// even offline.
  bool isExpired([DateTime? now]) {
    if (expiredOnServer) return true;
    final expiry = expiryDate;
    if (expiry == null) return false;
    return ManilaTime.day(now ?? DateTime.now()).isAfter(expiry);
  }

  CardState state([DateTime? now]) => switch (status) {
    CardStatus.revoked => CardState.revoked,
    CardStatus.inactive => CardState.inactive,
    CardStatus.active => isExpired(now) ? CardState.expired : CardState.valid,
  };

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
        expiryDate: ManilaTime.parseDateOnly(json['expiryDate']),
        expiredOnServer: json['expired'] == true,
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
    'expiryDate': expiryDate == null ? null : ManilaTime.queryDate(expiryDate!),
    'expired': expiredOnServer,
    'claimedAt': claimedAt?.toIso8601String(),
    'bnpcWeek': bnpcWeek?.toJson(),
  };
}

/// `GET /beneficiary/profile`.
class ProfileResponse {
  const ProfileResponse({required this.role, required this.cardholder});

  /// Always `cardholder`: the only beneficiary role.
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

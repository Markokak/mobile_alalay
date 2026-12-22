import '../../profile/domain/cardholder_profile.dart';

/// `user` in the claim and login answers.
class BeneficiaryUser {
  const BeneficiaryUser({required this.id, required this.role});

  final String id;

  /// Always `cardholder`: the only beneficiary role.
  final String role;

  factory BeneficiaryUser.fromJson(Map<String, dynamic> json) =>
      BeneficiaryUser(
        id: json['id'].toString(),
        role: (json['role'] as String?) ?? 'cardholder',
      );

  Map<String, dynamic> toJson() => {'id': id, 'role': role};
}

/// Answer of `POST /auth/claim` and `POST /auth/beneficiary/login`:
/// `{ token, tokenType, expiresAt, authMode, user, cardholder }`.
class LoginResponse {
  const LoginResponse({
    required this.token,
    required this.tokenType,
    required this.expiresAt,
    required this.authMode,
    required this.user,
    required this.cardholder,
  });

  final String token;
  final String tokenType;
  final DateTime? expiresAt;

  /// `password`, or `bypass` while the server's temporary login is on.
  final String authMode;
  final BeneficiaryUser user;
  final CardholderProfile cardholder;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The server did not return a session.');
    }
    return LoginResponse(
      token: token,
      tokenType: (json['tokenType'] as String?) ?? 'Bearer',
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? '')?.toUtc(),
      authMode: (json['authMode'] as String?) ?? 'password',
      user: BeneficiaryUser.fromJson(json['user'] as Map<String, dynamic>),
      cardholder: CardholderProfile.fromJson(
        json['cardholder'] as Map<String, dynamic>,
      ),
    );
  }
}

/// The signed-in session kept on the device. The token lives in secure
/// storage; nothing here holds the raw ID number.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.provisional,
    this.expiresAt,
  });

  final BeneficiaryUser user;

  /// Signed in through the server's temporary bypass.
  final bool provisional;
  final DateTime? expiresAt;

  bool isExpired([DateTime? now]) =>
      expiresAt != null &&
      !(now ?? DateTime.now()).toUtc().isBefore(expiresAt!);

  factory AuthSession.fromLogin(LoginResponse login) => AuthSession(
    user: login.user,
    provisional: login.authMode == 'bypass',
    expiresAt: login.expiresAt,
  );

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    user: BeneficiaryUser.fromJson(json['user'] as Map<String, dynamic>),
    provisional: json['provisional'] as bool? ?? false,
    expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? '')?.toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'provisional': provisional,
    'expiresAt': expiresAt?.toIso8601String(),
  };
}

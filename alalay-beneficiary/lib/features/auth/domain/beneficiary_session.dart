import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../profile/domain/cardholder_profile.dart';

/// Answer of `POST /auth/activation`:
/// `{ token, tokenType, expiresAt, cardholder }`. The session has no end date:
/// the cardholder stays signed in.
class ActivationResponse {
  const ActivationResponse({required this.token, required this.cardholder});

  final String token;
  final CardholderProfile cardholder;

  factory ActivationResponse.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The server did not return a session.');
    }
    return ActivationResponse(
      token: token,
      cardholder: CardholderProfile.fromJson(
        json['cardholder'] as Map<String, dynamic>,
      ),
    );
  }
}

/// This phone is signed in. The token lives in secure storage, not here.
class AuthSession {
  const AuthSession({required this.pinDueAt});

  /// The PIN was just accepted. Counted with the phone's own clock, so a phone
  /// with a wrong date is not asked again at once. The server counts with its
  /// own clock, and its answer `PIN_REQUIRED` comes first.
  AuthSession.pinAccepted()
    : pinDueAt = DateTime.now().toUtc().add(
        const Duration(days: AppConfig.pinValidDays),
      );

  /// The PIN is asked again from this moment on.
  final DateTime pinDueAt;

  /// Whether the PIN must be entered before anything else is shown.
  bool pinDue([DateTime? now]) =>
      !(now ?? DateTime.now()).toUtc().isBefore(pinDueAt);

  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      AuthSession(pinDueAt: DateTime.parse(json['pinDueAt'] as String).toUtc());

  Map<String, dynamic> toJson() => {'pinDueAt': pinDueAt.toIso8601String()};
}

/// Why this phone was signed out without the cardholder asking for it. The
/// start screen explains it.
enum SignedOutReason {
  otherPhone,
  deactivated,

  /// Any other reason, for example an app update that changed the sign-in.
  ended;

  static SignedOutReason of(ApiException error) => switch (error.code) {
    ApiException.signedOutOtherPhone => otherPhone,
    ApiException.accountDeactivated => deactivated,
    _ => ended,
  };
}

import 'cardholder.dart';

enum InvalidReason {
  notFound,
  inactive,
  unreadable,
  networkError;

  String get message => switch (this) {
    InvalidReason.notFound => 'No registered card with this number.',
    InvalidReason.inactive => 'This card is inactive in ALALAY.',
    InvalidReason.unreadable =>
      'The code could not be read. Try again or enter the ID number.',
    InvalidReason.networkError => 'Could not reach ALALAY to check the card. Check the connection and try again.',
  };
}

/// Outcome of a card check. Invalid results are only shown on screen; they
/// are never saved or sent anywhere.
sealed class VerificationResult {
  const VerificationResult();
}

final class Valid extends VerificationResult {
  const Valid(this.cardholder);
  final Cardholder cardholder;
}

final class Invalid extends VerificationResult {
  const Invalid(this.reason, this.maskedId);
  final InvalidReason reason;

  /// Masked form of the number that was checked.
  final String maskedId;
}

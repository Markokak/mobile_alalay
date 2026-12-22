import 'cardholder.dart';

/// Why a card cannot be used. Words for each live in the language files.
enum InvalidReason { notFound, inactive, expired, unreadable, networkError }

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
  const Invalid(
    this.reason,
    this.maskedId, {
    this.cardType,
    this.expiryDate,
    this.retryIdNumber,
  });

  final InvalidReason reason;

  /// Masked form of the number that was checked; null when no number could
  /// be read from the QR code.
  final String? maskedId;

  /// From the number's `SC-` or `PWD-` prefix.
  final CardType? cardType;

  /// The day the card expired (`reason == expired`).
  final DateTime? expiryDate;

  /// The raw number, kept in memory only so a check that failed for lack of
  /// a connection can be tried again. Never shown or stored.
  final String? retryIdNumber;
}

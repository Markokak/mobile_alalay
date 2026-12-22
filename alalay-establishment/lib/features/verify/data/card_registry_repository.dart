import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/manila_time.dart';
import '../domain/cardholder.dart';
import '../domain/verification_result.dart';

/// Checks an ID number against the ALALAY registry. Never connects to any
/// government database directly.
class CardRegistryRepository {
  CardRegistryRepository(this._api);

  final ApiClient _api;

  /// `GET /cards/verify/:idNumber` answers 200 for every check:
  /// `{ result: "valid", cardholder }` or
  /// `{ result: "invalid", reason: "notFound" | "inactive" | "expired" |
  /// "unreadable", expiryDate? }`.
  /// Invalid results are only shown; the server stores nothing about them.
  Future<VerificationResult> verify(String idNumber) async {
    final id = idNumber.trim().toUpperCase();
    final masked = IdMasker.mask(id);
    final cardType = CardType.fromIdNumber(id);
    try {
      final data = await _api.get<Map<String, dynamic>>(
        '/cards/verify/${Uri.encodeComponent(id)}',
      );
      if (data['result'] == 'valid') {
        final cardholder = Cardholder.fromJson(
          data['cardholder'] as Map<String, dynamic>,
        );
        if (cardholder.status != CardStatus.active) {
          return Invalid(InvalidReason.inactive, masked, cardType: cardType);
        }
        return Valid(cardholder);
      }
      return switch (data['reason']) {
        'expired' => Invalid(
          InvalidReason.expired,
          masked,
          cardType: cardType,
          expiryDate: ManilaTime.parseDateOnly(data['expiryDate']),
        ),
        'inactive' => Invalid(
          InvalidReason.inactive,
          masked,
          cardType: cardType,
        ),
        'unreadable' => const Invalid(InvalidReason.unreadable, null),
        _ => Invalid(InvalidReason.notFound, masked, cardType: cardType),
      };
    } on ApiException {
      return Invalid(
        InvalidReason.networkError,
        masked,
        cardType: cardType,
        retryIdNumber: id,
      );
    } on FormatException {
      return Invalid(
        InvalidReason.networkError,
        masked,
        cardType: cardType,
        retryIdNumber: id,
      );
    } on TypeError {
      // Unexpected response shape.
      return Invalid(
        InvalidReason.networkError,
        masked,
        cardType: cardType,
        retryIdNumber: id,
      );
    }
  }
}

final cardRegistryRepositoryProvider = Provider<CardRegistryRepository>(
  (ref) => CardRegistryRepository(ref.watch(apiClientProvider)),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/id_masker.dart';
import '../domain/cardholder.dart';
import '../domain/verification_result.dart';

/// Checks an ID number against the ALALAY registry. Never connects to any
/// government database directly.
class CardRegistryRepository {
  CardRegistryRepository(this._api);

  final ApiClient _api;

  /// `GET /cards/verify/:idNumber` answers 200 for every check:
  /// `{ result: "valid", cardholder }` or
  /// `{ result: "invalid", reason: "notFound" | "inactive" | "unreadable" }`.
  /// Invalid results are only shown; the server stores nothing about them.
  Future<VerificationResult> verify(String idNumber) async {
    final id = idNumber.trim().toUpperCase();
    final masked = IdMasker.mask(id);
    try {
      final data = await _api.get<Map<String, dynamic>>(
        '/cards/verify/${Uri.encodeComponent(id)}',
      );
      if (data['result'] == 'valid') {
        final cardholder = Cardholder.fromJson(
          data['cardholder'] as Map<String, dynamic>,
        );
        if (cardholder.status != CardStatus.active) {
          return Invalid(InvalidReason.inactive, masked);
        }
        return Valid(cardholder);
      }
      return Invalid(switch (data['reason']) {
        'inactive' => InvalidReason.inactive,
        'unreadable' => InvalidReason.unreadable,
        _ => InvalidReason.notFound,
      }, masked);
    } on ApiException {
      return Invalid(InvalidReason.networkError, masked);
    } on FormatException {
      return Invalid(InvalidReason.networkError, masked);
    } on TypeError {
      // Unexpected response shape.
      return Invalid(InvalidReason.networkError, masked);
    }
  }
}

final cardRegistryRepositoryProvider = Provider<CardRegistryRepository>(
  (ref) => CardRegistryRepository(ref.watch(apiClientProvider)),
);

import 'package:capstone_alalay/core/network/api_client.dart';
import 'package:capstone_alalay/core/network/api_exception.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _error(String code, [Map<String, dynamic>? details]) => {
  'error': {'code': code, 'message': 'Server text.', 'details': ?details},
};

void main() {
  group('ApiException.fromStatus reads the server error body', () {
    test('code, message and details', () {
      final e = ApiException.fromStatus(
        401,
        _error('PIN_INVALID', {'attemptsRemaining': 3}),
      );
      expect(e.type, ApiErrorType.unauthorized);
      expect(e.code, 'PIN_INVALID');
      expect(e.message, 'Server text.');
      expect(e.details?['attemptsRemaining'], 3);
    });

    test('only session codes end the session', () {
      for (final code in ['AUTH_REQUIRED', 'TOKEN_EXPIRED', 'TOKEN_INVALID']) {
        expect(ApiException.fromStatus(401, _error(code)).endsSession, isTrue);
      }
      for (final code in ['PIN_INVALID', 'INVALID_CREDENTIALS']) {
        expect(ApiException.fromStatus(401, _error(code)).endsSession, isFalse);
      }
      // A 401 without a body is treated as a lost session.
      expect(ApiException.fromStatus(401, null).endsSession, isTrue);
      expect(
        ApiException.fromStatus(403, _error('FORBIDDEN')).endsSession,
        isFalse,
      );
    });

    test('status mapping', () {
      expect(ApiException.fromStatus(423, null).type, ApiErrorType.locked);
      expect(ApiException.fromStatus(429, null).type, ApiErrorType.rateLimited);
      expect(ApiException.fromStatus(415, null).type, ApiErrorType.validation);
      expect(ApiException.fromStatus(422, null).type, ApiErrorType.validation);
      expect(ApiException.fromStatus(409, null).type, ApiErrorType.conflict);
      expect(ApiException.fromStatus(503, null).type, ApiErrorType.server);
    });
  });

  group('DiscountTransaction.fromJson', () {
    final server = {
      'id': '665f1c2b9a1e4b0012345678',
      'reference': 'ALY-26-0000042',
      'cardholderIdNumberMasked': 'SC-****-****-*041',
      'cardholderName': 'SAMPLE Rosa Dela Cruz',
      'cardType': 'sc',
      'establishmentId': '665f1c2b9a1e4b0012345679',
      'cashierName': 'Ana',
      'createdAt': '2026-12-01T02:30:00.000Z',
      'totalCentavos': 125050,
      'discountCentavos': 25010,
      'discountType': 'five',
      'itemCategories': ['bnpc'],
      'receiptStatus': 'needsReview',
      'cashierCorrected': true,
      'flags': ['overBnpcWeeklyCap'],
      'receiptNumber': null,
      'receiptImageUrl': '/v1/transactions/ALY-26-0000042/receipt-image',
    };

    test('reads the server view', () {
      final t = DiscountTransaction.fromJson(server);
      expect(t.cardholderId, 'SC-****-****-*041');
      expect(t.cardType, CardType.sc);
      expect(t.discountType, DiscountType.five);
      expect(t.receiptStatus, ReceiptStatus.needsReview);
      expect(t.flags, [TransactionFlags.overBnpcWeeklyCap]);
      expect(t.receiptImagePath, server['receiptImageUrl']);
      expect(t.createdAt.isUtc, isFalse);
    });

    test('round-trips through the local cache format', () {
      final t = DiscountTransaction.fromJson(server);
      final again = DiscountTransaction.fromJson(t.toJson());
      expect(again.cardholderId, t.cardholderId);
      expect(again.reference, t.reference);
      expect(again.totalCentavos, t.totalCentavos);
    });

    test('a missing masked ID does not break the list', () {
      final t = DiscountTransaction.fromJson({
        ...server,
        'cardholderIdNumberMasked': null,
      });
      expect(t.cardholderId, '—');
    });
  });

  group('ApiClient.resolve', () {
    final api = ApiClient(Dio(BaseOptions(baseUrl: 'http://10.0.2.2:3000/v1')));

    test('server paths starting with / are taken from the server root', () {
      expect(
        api.resolve('/v1/transactions/ALY-26-0000042/receipt-image'),
        'http://10.0.2.2:3000/v1/transactions/ALY-26-0000042/receipt-image',
      );
    });

    test('relative paths are under the base URL; absolute URLs unchanged', () {
      expect(
        api.resolve('transactions'),
        'http://10.0.2.2:3000/v1/transactions',
      );
      expect(api.resolve('https://x.test/a.jpg'), 'https://x.test/a.jpg');
    });
  });
}

import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _error(String code) => {
  'error': {'code': code, 'message': 'Server text.'},
};

void main() {
  test('reads code and message from the error body', () {
    final e = ApiException.fromStatus(422, _error('CARD_REVOKED'));
    expect(e.type, ApiErrorType.validation);
    expect(e.code, 'CARD_REVOKED');
    expect(e.message, 'Server text.');
  });

  test('only session codes end the session', () {
    for (final code in [
      'AUTH_REQUIRED',
      'TOKEN_EXPIRED',
      'TOKEN_INVALID',
      'SIGNED_OUT_OTHER_PHONE',
      'ACCOUNT_DEACTIVATED',
    ]) {
      expect(ApiException.fromStatus(401, _error(code)).endsSession, isTrue);
    }
    for (final (status, code) in [
      (401, 'PIN_INVALID'),
      (403, 'PIN_REQUIRED'),
      (423, 'PIN_LOCKED'),
      // At activation, before there is a session.
      (403, 'ACCOUNT_DEACTIVATED'),
    ]) {
      final e = ApiException.fromStatus(status, _error(code));
      expect(e.endsSession, isFalse, reason: code);
      expect(e.asksForPin, code == 'PIN_REQUIRED');
    }
  });

  test('423 and 429', () {
    expect(
      ApiException.fromStatus(423, _error('PIN_LOCKED')).type,
      ApiErrorType.locked,
    );
    expect(ApiException.fromStatus(429, null).type, ApiErrorType.rateLimited);
  });
}

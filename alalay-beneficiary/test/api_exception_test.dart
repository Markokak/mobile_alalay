import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _error(String code) => {
  'error': {'code': code, 'message': 'Server text.'},
};

void main() {
  test('reads code and message from the error body', () {
    final e = ApiException.fromStatus(400, _error('CLAIM_MISMATCH'));
    expect(e.type, ApiErrorType.validation);
    expect(e.code, 'CLAIM_MISMATCH');
    expect(e.message, 'Server text.');
  });

  test('only session codes end the session', () {
    for (final code in ['AUTH_REQUIRED', 'TOKEN_EXPIRED', 'TOKEN_INVALID']) {
      expect(ApiException.fromStatus(401, _error(code)).endsSession, isTrue);
    }
    for (final code in ['INVALID_CREDENTIALS', 'ACCOUNT_DISABLED']) {
      expect(ApiException.fromStatus(401, _error(code)).endsSession, isFalse);
    }
  });

  test('409 ALREADY_CLAIMED and 429', () {
    expect(
      ApiException.fromStatus(409, _error('ALREADY_CLAIMED')).type,
      ApiErrorType.conflict,
    );
    expect(ApiException.fromStatus(429, null).type, ApiErrorType.rateLimited);
  });
}

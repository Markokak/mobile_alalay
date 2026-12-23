import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

// Sample data for tests only. Every name, number and store here is made up.

const estId = 'est-test-1';

/// A valid Senior Citizen card.
const validScId = 'SC-TEST-0187-2041';

/// A valid PWD card.
const validPwdId = 'PWD-TEST-0001-0042';

/// Cards the sample registry answers as not valid.
const expiredId = 'SC-TEST-0000-0011';
const inactiveId = 'SC-TEST-0000-0012';
const unknownId = 'SC-TEST-9999-0013';
const revokedId = 'SC-TEST-0000-0014';

Map<String, dynamic> establishmentJson() => {
  'id': estId,
  'name': 'SAMPLE Botika',
  'branch': 'Test Branch',
  'branchCode': 'BR-TEST-01',
  'businessType': 'pharmacy',
};

Map<String, dynamic> loginJson() => {
  'token': 'test-token',
  'tokenType': 'Bearer',
  'expiresAt': '2099-01-01T00:00:00.000Z',
  'authMode': 'password',
  'establishment': establishmentJson(),
};

/// Names a cashier on duty types.
const cashierAna = 'SAMPLE Ana Reyes';
const cashierBen = 'SAMPLE Ben Cruz';

Map<String, dynamic> cardholderJson({
  String idNumber = validScId,
  String cardType = 'sc',
  String? displayName = 'SAMPLE Rosa Dela Cruz',
  String status = 'active',
  String? expiryDate = '2030-12-31',
  int usedBnpc = 0,
  int capBnpc = 12500,
}) => {
  'idNumber': idNumber,
  'cardType': cardType,
  'displayName': displayName,
  'barangay': 'Sample Barangay',
  'status': status,
  'expiryDate': expiryDate,
  'currentWeekBnpcDiscountCentavos': usedBnpc,
  'bnpcWeeklyCapCentavos': capBnpc,
};

/// The answer of `GET /cards/verify/:idNumber` for the sample registry.
Map<String, dynamic> verifyJson(String id) => switch (id) {
  validScId => {'result': 'valid', 'cardholder': cardholderJson()},
  validPwdId => {
    'result': 'valid',
    'cardholder': cardholderJson(
      idNumber: validPwdId,
      cardType: 'pwd',
      displayName: 'SAMPLE Jose Santos',
    ),
  },
  expiredId => {
    'result': 'invalid',
    'reason': 'expired',
    'maskedId': 'SC-****-****-*011',
    'expiryDate': '2026-01-31',
  },
  inactiveId => {
    'result': 'invalid',
    'reason': 'inactive',
    'maskedId': 'SC-****-****-*012',
  },
  revokedId => {
    'result': 'invalid',
    'reason': 'revoked',
    'maskedId': 'SC-****-****-*014',
  },
  _ => {'result': 'invalid', 'reason': 'notFound', 'maskedId': null},
};

Map<String, dynamic> transactionJson({
  String reference = 'ALY-26-0000042',
  String masked = 'SC-****-****-*041',
  String? cardholderName = 'SAMPLE Rosa Dela Cruz',
  String cardType = 'sc',
  String createdAt = '2026-12-22T02:30:00.000Z',
  int? totalCentavos = 47000,
  int? discountCentavos = 8393,
  String? discountType = 'twenty',
  List<String> itemCategories = const ['medicine'],
  String receiptStatus = 'ok',
  List<String> reviewReasons = const [],
  String? receiptNumber,
  String? receiptImageUrl = '/v1/transactions/ALY-26-0000042/receipt-image',
  String cashierName = cashierAna,
}) => {
  'id': 'id-$reference',
  'reference': reference,
  'cardholderIdNumberMasked': masked,
  'cardholderName': cardholderName,
  'cardType': cardType,
  'establishmentId': estId,
  'cashierName': cashierName,
  'createdAt': createdAt,
  'totalCentavos': totalCentavos,
  'discountCentavos': discountCentavos,
  'discountType': discountType,
  'itemCategories': itemCategories,
  'receiptStatus': receiptStatus,
  'reviewReasons': reviewReasons,
  'receiptNumber': receiptNumber,
  'receiptImageUrl': receiptImageUrl,
};

/// A receipt saved for review because of [reason] (`unclear` or
/// `wrongValues`). The API sends no values for it until staff checked it.
Map<String, dynamic> unconfirmedJson({
  required String reference,
  required String createdAt,
  String reason = 'unclear',
}) => transactionJson(
  reference: reference,
  createdAt: createdAt,
  totalCentavos: null,
  discountCentavos: null,
  discountType: null,
  itemCategories: const [],
  receiptStatus: 'needsReview',
  reviewReasons: [reason],
  receiptImageUrl: '/v1/transactions/$reference/receipt-image',
);

Map<String, dynamic> pageJson(List<Map<String, dynamic>> items) => {
  'items': items,
  'page': 1,
  'limit': 200,
  'total': items.length,
};

Map<String, dynamic> errorJson(String code, [Map<String, dynamic>? details]) =>
    {
      'error': {'code': code, 'message': 'Server text.', 'details': ?details},
    };

/// Dio adapter that answers from [handler] and records requests. Test-only.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    // Read the body as a connection would, so an uploaded file is closed.
    await requestStream?.drain<void>();
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(
  int status,
  Object body, {
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    ...headers,
  },
);

/// A request that never reaches the server.
Never offline(RequestOptions options) => throw DioException(
  requestOptions: options,
  type: DioExceptionType.connectionError,
);

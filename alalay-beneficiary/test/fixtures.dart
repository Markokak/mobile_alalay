import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Server-shaped JSON, copied from alalay-backend/src/services/views.js and
/// bnpcUsage.js.
Map<String, dynamic> bnpcWeekJson({int used = 5000, int cap = 12500}) => {
  'weekStart': '2026-12-20T16:00:00.000Z',
  'weekEnd': '2026-12-27T16:00:00.000Z',
  'usedCentavos': used,
  'capCentavos': cap,
  'remainingCentavos': (cap - used).clamp(0, cap),
  'transactionCount': 1,
};

Map<String, dynamic> profileJson({String cardType = 'sc'}) => {
  'idNumberMasked': cardType == 'sc'
      ? 'SC-****-****-*041'
      : 'PWD-****-****-*566',
  'cardType': cardType,
  'displayName': 'SAMPLE Rosa Dela Cruz',
  'barangay': 'Batasan Hills',
  'status': 'active',
  'claimedAt': '2026-12-01T03:00:00.000Z',
  'bnpcWeek': bnpcWeekJson(),
};

Map<String, dynamic> loginJson({
  String authMode = 'password',
  String expiresAt = '2099-01-01T00:00:00.000Z',
}) => {
  'token': 'header.payload.signature',
  'tokenType': 'Bearer',
  'expiresAt': expiresAt,
  'authMode': authMode,
  'user': {'id': '665f1c2b9a1e4b0012345670', 'role': 'cardholder'},
  'cardholder': profileJson(),
};

Map<String, dynamic> transactionJson({
  String id = '665f1c2b9a1e4b0012345678',
  String createdAt = '2026-12-21T02:30:00.000Z',
}) => {
  'id': id,
  'reference': 'ALY-26-0000042',
  'createdAt': createdAt,
  'cardType': 'sc',
  'establishment': {
    'name': 'Botika Demo',
    'branch': 'Commonwealth',
    'businessType': 'pharmacy',
  },
  'totalCentavos': 125050,
  'discountCentavos': 25010,
  'discountType': 'twenty',
  'itemCategories': ['medicine'],
  'receiptStatus': 'ok',
};

Map<String, dynamic> announcementJson() => {
  'id': '665f1c2b9a1e4b0012345679',
  'title': 'SAMPLE: Free flu vaccines',
  'body': 'SAMPLE announcement.',
  'targetCardType': 'sc',
  'barangay': null,
  'source': 'osca',
  'createdAt': '2026-12-18T01:00:00.000Z',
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
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Never offline(RequestOptions options) => throw DioException(
  requestOptions: options,
  type: DioExceptionType.connectionError,
);

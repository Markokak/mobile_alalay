import 'dart:async';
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

Map<String, dynamic> profileJson({
  String cardType = 'sc',
  String status = 'active',
  String? expiryDate,
  bool expired = false,
}) => {
  'idNumberMasked': cardType == 'sc'
      ? 'SC-****-****-*041'
      : 'PWD-****-****-*566',
  'cardType': cardType,
  'displayName': 'SAMPLE Rosa Dela Cruz',
  'barangay': 'Batasan Hills',
  'status': status,
  'expiryDate': expiryDate,
  'expired': expired,
  'claimedAt': '2026-12-01T03:00:00.000Z',
  'bnpcWeek': bnpcWeekJson(),
};

/// `GET /beneficiary/savings-summary`. [withoutAmountCount] receipts are
/// still under review and in none of the totals.
Map<String, dynamic> savingsSummaryJson({int withoutAmountCount = 0}) => {
  'totalDiscountCentavos': 30010,
  'transactionCount': 2,
  'withoutAmountCount': withoutAmountCount,
  'byDiscountType': {
    'twenty': {'discountCentavos': 25010, 'transactionCount': 1},
    'five': {'discountCentavos': 5000, 'transactionCount': 1},
    'mixed': {'discountCentavos': 0, 'transactionCount': 0},
  },
};

/// The summary of a card without confirmed purchases.
Map<String, dynamic> emptySummaryJson({int withoutAmountCount = 0}) => {
  'totalDiscountCentavos': 0,
  'transactionCount': 0,
  'withoutAmountCount': withoutAmountCount,
  'byDiscountType': {
    for (final type in ['twenty', 'five', 'mixed'])
      type: {'discountCentavos': 0, 'transactionCount': 0},
  },
};

/// One item of `GET /beneficiary/establishments`.
Map<String, dynamic> establishmentJson({
  String name = 'Botika Demo',
  String branch = 'Commonwealth',
  String businessType = 'pharmacy',
}) => {'name': name, 'branch': branch, 'businessType': businessType};

/// A list page as the API sends it.
Map<String, dynamic> pageJson(
  List<Map<String, dynamic>> items, {
  int page = 1,
  int limit = 20,
  int? total,
}) => {
  'items': items,
  'page': page,
  'limit': limit,
  'total': total ?? items.length,
};

/// `POST /auth/activation`. The session has no end date.
Map<String, dynamic> activationJson() => {
  'token': 'header.payload.signature',
  'tokenType': 'Bearer',
  'expiresAt': null,
  'cardholder': profileJson(),
};

Map<String, dynamic> transactionJson({
  String id = '665f1c2b9a1e4b0012345678',
  String createdAt = '2026-12-21T02:30:00.000Z',
  String reference = 'ALY-26-0000042',
  String storeName = 'Botika Demo',
  String branch = 'Commonwealth',
  String businessType = 'pharmacy',
  int discountCentavos = 25010,
  String discountType = 'twenty',
  String receiptStatus = 'ok',
}) => {
  'id': id,
  'reference': reference,
  'createdAt': createdAt,
  'cardType': 'sc',
  'establishment': {
    'name': storeName,
    'branch': branch,
    'businessType': businessType,
  },
  'totalCentavos': 125050,
  'discountCentavos': discountCentavos,
  'discountType': discountType,
  'itemCategories': ['medicine'],
  'receiptStatus': receiptStatus,
};

/// A purchase whose receipt could not be read: the API sends no amounts, no
/// discount type and no items until staff have checked the photo.
Map<String, dynamic> unconfirmedJson({
  String id = '665f1c2b9a1e4b0012345699',
  String reference = 'ALY-26-0000044',
  String createdAt = '2026-12-22T02:30:00.000Z',
}) => {
  ...transactionJson(
    id: id,
    reference: reference,
    createdAt: createdAt,
    receiptStatus: 'needsReview',
  ),
  'totalCentavos': null,
  'discountCentavos': null,
  'discountType': null,
  'itemCategories': <String>[],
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

  FutureOr<ResponseBody> Function(RequestOptions options) handler;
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

/// An error as the server sends it.
ResponseBody errorBody(
  int status,
  String code, [
  Map<String, dynamic>? details,
]) => jsonBody(status, {
  'error': {'code': code, 'message': 'Server text.', 'details': ?details},
});

/// 204: done, and nothing to say.
ResponseBody noContent() => ResponseBody.fromString('', 204);

Never offline(RequestOptions options) => throw DioException(
  requestOptions: options,
  type: DioExceptionType.connectionError,
);

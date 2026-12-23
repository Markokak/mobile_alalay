import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class BeneficiaryDemoApiAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    var path = options.uri.path;
    if (path.startsWith('/v1/')) path = path.substring(3);

    final Object? body = switch ('${options.method.toUpperCase()} $path') {
      'POST /auth/activation/check' || 'POST /beneficiary/pin' => null,
      'POST /auth/activation' => {
        'token': 'alalay-demo-beneficiary',
        'tokenType': 'Bearer',
        'expiresAt': null,
        'cardholder': _profile,
      },
      'GET /beneficiary/profile' => {
        'role': 'cardholder',
        'cardholder': _profile,
      },
      'GET /beneficiary/bnpc-usage' => _bnpcWeek,
      'GET /beneficiary/savings-summary' => _savings,
      'GET /beneficiary/transactions' => _page(_transactions),
      'GET /announcements' => _page(_announcements),
      'GET /beneficiary/establishments' => _page(_establishments),
      _ => null,
    };

    if (body == null &&
        const {
          'POST /auth/activation/check',
          'POST /beneficiary/pin',
        }.contains('${options.method.toUpperCase()} $path')) {
      return ResponseBody.fromString('', 204);
    }
    if (body == null) {
      return _json(404, {
        'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
      });
    }
    return _json(200, body);
  }

  @override
  void close({bool force = false}) {}

  static const _bnpcWeek = {
    'weekStart': '2026-12-20T16:00:00.000Z',
    'weekEnd': '2026-12-27T16:00:00.000Z',
    'usedCentavos': 5000,
    'capCentavos': 12500,
    'remainingCentavos': 7500,
    'transactionCount': 1,
  };

  static const _profile = {
    'idNumberMasked': 'SC-****-****-*041',
    'cardType': 'sc',
    'displayName': 'SAMPLE Rosa Dela Cruz',
    'barangay': 'Batasan Hills',
    'status': 'active',
    'expiryDate': '2030-12-31',
    'expired': false,
    'claimedAt': '2026-12-01T03:00:00.000Z',
    'bnpcWeek': _bnpcWeek,
  };

  static const _savings = {
    'totalDiscountCentavos': 30010,
    'transactionCount': 2,
    'withoutAmountCount': 0,
    'byDiscountType': {
      'twenty': {'discountCentavos': 25010, 'transactionCount': 1},
      'five': {'discountCentavos': 5000, 'transactionCount': 1},
      'mixed': {'discountCentavos': 0, 'transactionCount': 0},
    },
  };

  static const _transactions = [
    {
      'id': 'demo-transaction-1',
      'reference': 'ALY-26-0000042',
      'createdAt': '2026-12-21T02:30:00.000Z',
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
    },
    {
      'id': 'demo-transaction-2',
      'reference': 'ALY-26-0000043',
      'createdAt': '2026-12-20T02:30:00.000Z',
      'cardType': 'sc',
      'establishment': {
        'name': 'Grocery Demo',
        'branch': 'Batasan Hills',
        'businessType': 'grocery',
      },
      'totalCentavos': 100000,
      'discountCentavos': 5000,
      'discountType': 'five',
      'itemCategories': ['bnpc'],
      'receiptStatus': 'ok',
    },
  ];

  static const _announcements = [
    {
      'id': 'demo-announcement-1',
      'title': 'SAMPLE: Free flu vaccines',
      'body': 'SAMPLE announcement for demo mode.',
      'targetCardType': 'sc',
      'barangay': null,
      'source': 'osca',
      'createdAt': '2026-12-18T01:00:00.000Z',
    },
  ];

  static const _establishments = [
    {
      'name': 'Botika Demo',
      'branch': 'Commonwealth',
      'businessType': 'pharmacy',
    },
    {
      'name': 'Grocery Demo',
      'branch': 'Batasan Hills',
      'businessType': 'grocery',
    },
    {
      'name': 'Restaurant Demo',
      'branch': 'Fairview',
      'businessType': 'restaurant',
    },
  ];

  static Map<String, Object?> _page(List<Object?> items) => {
    'items': items,
    'page': 1,
    'limit': 200,
    'total': items.length,
  };

  static ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

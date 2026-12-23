import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class EstablishmentDemoApiAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    var path = options.uri.path;
    if (path.startsWith('/v1/')) path = path.substring(3);

    final method = options.method.toUpperCase();
    if (method == 'POST' && path == '/auth/login') {
      return _json(200, {
        'token': 'alalay-demo-establishment',
        'tokenType': 'Bearer',
        'expiresAt': '2099-01-01T00:00:00.000Z',
        'authMode': 'demo',
        'establishment': _establishment,
      });
    }
    if (method == 'GET' && path == '/transactions') {
      return _json(200, _page(_transactions));
    }
    if (method == 'GET' && path.startsWith('/transactions/')) {
      return _json(200, {'transaction': _transactions.first});
    }
    if (method == 'GET' && path.startsWith('/cards/verify/')) {
      final id = Uri.decodeComponent(path.substring('/cards/verify/'.length));
      final pwd = id.toUpperCase().startsWith('PWD-');
      return _json(200, {
        'result': 'valid',
        'cardholder': {
          'idNumber': id,
          'cardType': pwd ? 'pwd' : 'sc',
          'displayName': pwd ? 'SAMPLE Jose Santos' : 'SAMPLE Rosa Dela Cruz',
          'status': 'active',
          'expiryDate': '2030-12-31',
        },
      });
    }
    if (method == 'POST' && path == '/transactions') {
      return _json(201, {'transaction': _transactions.first});
    }
    return _json(404, {
      'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
    });
  }

  @override
  void close({bool force = false}) {}

  static const _establishment = {
    'id': 'demo-establishment',
    'name': 'SAMPLE Botika Demo',
    'branch': 'Commonwealth',
    'branchCode': 'DEMO-01',
    'businessType': 'pharmacy',
  };

  static const _transactions = [
    {
      'id': 'demo-transaction-1',
      'reference': 'ALY-26-0000042',
      'cardholderIdNumberMasked': 'SC-****-****-*041',
      'cardholderName': 'SAMPLE Rosa Dela Cruz',
      'cardType': 'sc',
      'establishmentId': 'demo-establishment',
      'cashierName': 'SAMPLE Ana Reyes',
      'createdAt': '2026-12-22T02:30:00.000Z',
      'totalCentavos': 47000,
      'discountCentavos': 8393,
      'discountType': 'twenty',
      'itemCategories': ['medicine'],
      'receiptStatus': 'ok',
      'reviewReasons': <String>[],
      'receiptNumber': null,
      'receiptImageUrl': null,
    },
    {
      'id': 'demo-transaction-2',
      'reference': 'ALY-26-0000041',
      'cardholderIdNumberMasked': 'PWD-****-****-*566',
      'cardholderName': 'SAMPLE Jose Santos',
      'cardType': 'pwd',
      'establishmentId': 'demo-establishment',
      'cashierName': 'SAMPLE Ana Reyes',
      'createdAt': '2026-12-21T02:30:00.000Z',
      'totalCentavos': 25000,
      'discountCentavos': 5000,
      'discountType': 'five',
      'itemCategories': ['medicine'],
      'receiptStatus': 'needsReview',
      'reviewReasons': ['unclear'],
      'receiptNumber': null,
      'receiptImageUrl': null,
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

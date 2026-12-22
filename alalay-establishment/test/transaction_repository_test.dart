import 'dart:io';

import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
import 'package:capstone_alalay/features/transactions/data/transaction_repository.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'helpers/test_app.dart';

// Runs outside widget tests, so real files can be written and read.

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _upload = 'PUT /transactions/ALY-26-0000100/receipt-image';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late File photo;
  late FakeBackend backend;
  late TransactionRepository repository;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('alalay_test_');
    photo = File('${temp.path}/camera.jpg')
      ..writeAsBytesSync(const [0xFF, 0xD8, 0xFF, 0xD9]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (_) async => temp.path);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
    repository = TransactionRepository(
      backend.client,
      LocalStorageService(
        await SharedPreferences.getInstance(),
        const FlutterSecureStorage(),
      ),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    await temp.delete(recursive: true);
  });

  NewTransaction draft({String? photoPath, String requestId = 'request-1'}) =>
      NewTransaction(
        cardholder: Cardholder.fromJson(cardholderJson()),
        establishmentId: estId,
        cashierName: cashierAna['name']!,
        totalCentavos: 47000,
        discountCentavos: 8393,
        discountType: DiscountType.twenty,
        itemCategories: const [ItemCategory.medicine],
        receiptStatus: ReceiptStatus.needsReview,
        cashierCorrected: true,
        clientRequestId: requestId,
        receiptImagePath: photoPath ?? photo.path,
      );

  List<RequestOptions> uploads() => [
    for (final r in backend.requests)
      if (r.method == 'PUT') r,
  ];

  test('the photo is uploaded with the record and kept on the phone', () async {
    final saved = await repository.create(draft());

    expect(uploads(), hasLength(1));
    expect(uploads().single.path, '/transactions/ALY-26-0000100/receipt-image');
    expect(uploads().single.data, isA<FormData>());
    expect(saved.photoPending, isFalse);
    final kept = saved.transaction.receiptImagePath!;
    expect(kept, endsWith('ALY-26-0000100.jpg'));
    expect(File(kept).existsSync(), isTrue);
  });

  test('no connection for the upload: saved, photo kept for later', () async {
    backend.routes[_upload] = offline;
    final saved = await repository.create(draft());

    expect(saved.transaction.reference, 'ALY-26-0000100');
    expect(saved.photoPending, isTrue);
    expect(File(saved.transaction.receiptImagePath!).existsSync(), isTrue);
  });

  test('photos turned off on the server: saved, nothing waiting', () async {
    backend.routes[_upload] = (_) =>
        jsonBody(409, errorJson('IMAGES_DISABLED'));
    final saved = await repository.create(draft());
    expect(saved.photoPending, isFalse);
  });

  test('the photo file is gone: saved, nothing waiting to upload', () async {
    final saved = await repository.create(
      draft(photoPath: '${temp.path}/missing.jpg'),
    );
    expect(uploads(), isEmpty);
    expect(saved.photoPending, isFalse);
  });

  test('saving again with the same clientRequestId returns the first '
      'record', () async {
    final first = await repository.create(draft());
    final again = await repository.create(draft());

    expect(again.transaction.reference, first.transaction.reference);
    expect(backend.transactions, hasLength(1));
    final ids = {
      for (final r in backend.requestsTo('POST', '/transactions'))
        FakeBackend.bodyOf(r)['clientRequestId'],
    };
    expect(ids, {'request-1'});
  });
}

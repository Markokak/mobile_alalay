import 'dart:io';

import 'package:capstone_alalay/core/network/api_exception.dart';
import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/features/auth/data/auth_repository.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
import 'package:capstone_alalay/features/transactions/data/pending_save_store.dart';
import 'package:capstone_alalay/features/transactions/data/transaction_repository.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:capstone_alalay/features/transactions/domain/new_transaction.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'helpers/samples.dart';
import 'helpers/test_app.dart';

// Runs outside widget tests, so real files can be written and read.

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late File photo;
  late FakeBackend backend;
  late LocalStorageService storage;
  late PendingSaveStore pendingSaves;
  late TransactionRepository repository;

  /// Reads real files, as the app does.
  final readPhoto = ProviderContainer().read(photoReaderProvider);

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('alalay_test_');
    photo = File('${temp.path}/camera.jpg')
      ..writeAsBytesSync(samplePhoto);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (_) async => temp.path);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
    storage = LocalStorageService(
      await SharedPreferences.getInstance(),
      const FlutterSecureStorage(),
    );
    pendingSaves = PendingSaveStore(storage);
    repository = TransactionRepository(
      backend.client,
      storage,
      pendingSaves,
      readPhoto,
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    await temp.delete(recursive: true);
  });

  NewTransaction draft({
    String? photoPath,
    String requestId = 'request-1',
    int? total = 47000,
    int? discount = 8393,
    DiscountType? type = DiscountType.twenty,
    List<ReviewReason> reasons = const [],
  }) => NewTransaction(
    cardholder: Cardholder.fromJson(cardholderJson()),
    establishmentId: estId,
    cashierName: cashierAna,
    totalCentavos: total,
    discountCentavos: discount,
    discountType: type,
    itemCategories: const [ItemCategory.medicine],
    reviewReasons: reasons,
    clientRequestId: requestId,
    receiptImagePath: photoPath ?? photo.path,
  );

  test('the values and the photo go in one request; no copy of the photo '
      'stays on the phone', () async {
    final saved = await repository.create(draft());

    final request = backend.requests.single;
    expect((request.method, request.path), ('POST', '/transactions'));
    expect(FakeBackend.bodyOf(request)['totalCentavos'], 47000);
    final sent = FakeBackend.photosOf(request).single;
    expect(sent.length, samplePhoto.length);
    expect('${sent.contentType}', 'image/jpeg');

    expect(saved.reference, 'ALY-26-0000100');
    expect(saved.receiptStatus, ReceiptStatus.ok);
    // The app shows the photo from the server.
    expect(saved.receiptImageUrl, photoUrl('ALY-26-0000100'));
    expect(temp.listSync(recursive: true), hasLength(1));
  });

  test('values that could not be read: sent empty, kept empty in the saved '
      'copy', () async {
    final saved = await repository.create(
      draft(
        discount: null,
        type: null,
        reasons: const [ReviewReason.unclear],
      ),
    );
    final body = FakeBackend.bodyOf(backend.requests.single);
    expect(body['totalCentavos'], 47000);
    expect(body['discountCentavos'], isNull);
    expect(body['discountType'], isNull);
    expect(body['reviewReasons'], ['unclear']);

    for (final tx in [
      saved,
      (await repository.fetchOne(estId, saved.reference))!,
    ]) {
      expect(tx.needsReview, isTrue);
      expect(tx.totalCentavos, isNull);
      expect(tx.discountCentavos, isNull);
    }
  });

  test('no photo, no record: the server refuses it and nothing waits', () async {
    await expectLater(
      repository.create(draft(photoPath: '${temp.path}/missing.jpg')),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'IMAGE_REQUIRED'),
      ),
    );
    expect(FakeBackend.photosOf(backend.requests.single), isEmpty);
    expect(backend.transactions, isEmpty);
    expect(pendingSaves.readAll(estId), isEmpty);
  });

  test('saving again with the same clientRequestId returns the first '
      'record', () async {
    final first = await repository.create(draft());
    final again = await repository.create(draft());

    expect(again.reference, first.reference);
    expect(backend.transactions, hasLength(1));
    final ids = {
      for (final r in backend.requestsTo('POST', '/transactions'))
        FakeBackend.bodyOf(r)['clientRequestId'],
    };
    expect(ids, {'request-1'});
  });

  group('No connection when the records are loaded', () {
    const list = 'GET /transactions';
    const one = 'GET /transactions/ALY-26-0000011';

    /// Recent, so the saved copy keeps it whatever the date of the test run.
    List<Map<String, dynamic>> recent() => [
      transactionJson(
        reference: 'ALY-26-0000011',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    ];

    test('nothing saved on the phone: the error is reported, not an empty '
        'list', () async {
      backend.routes[list] = offline;
      await expectLater(
        repository.fetchRecent(estId),
        throwsA(
          isA<ApiException>().having((e) => e.isConnectivity, 'offline', true),
        ),
      );
    });

    test('a saved copy is returned with the reason', () async {
      backend.transactions = recent();
      final fresh = await repository.fetchRecent(estId);
      expect(fresh.fromCache, isFalse);

      backend.routes[list] = offline;
      final saved = await repository.fetchRecent(estId);
      expect(saved.fromCache, isTrue);
      expect(saved.error!.isConnectivity, isTrue);
      expect(saved.savedAt, isNotNull);
      expect(saved.items.single.reference, 'ALY-26-0000011');
    });

    test('a store without transactions: its empty list counts as a saved '
        'copy', () async {
      await repository.fetchRecent(estId);
      backend.routes[list] = offline;
      final saved = await repository.fetchRecent(estId);
      expect(saved.items, isEmpty);
      expect(saved.fromCache, isTrue);
    });

    test('one record: the saved copy, else the error; null only when the '
        'server does not have it', () async {
      backend.transactions = recent();
      expect(await repository.fetchOne(estId, 'ALY-26-9999999'), isNull);

      backend.routes[one] = offline;
      await expectLater(
        repository.fetchOne(estId, 'ALY-26-0000011'),
        throwsA(isA<ApiException>()),
      );

      await repository.fetchRecent(estId);
      final saved = await repository.fetchOne(estId, 'ALY-26-0000011');
      expect(saved!.reference, 'ALY-26-0000011');
    });
  });

  group('A save the server did not confirm', () {
    const post = 'POST /transactions';

    /// The server saves the record, but its answer never arrives.
    Object lostAnswer(RequestOptions o) {
      backend.saveTransaction(o);
      return offline(o);
    }

    Future<void> failToSave(NewTransaction draft) =>
        expectLater(repository.create(draft), throwsA(isA<ApiException>()));

    test('is kept with its clientRequestId, values and photo, but without '
        'the ID number', () async {
      backend.routes[post] = offline;
      await failToSave(draft());

      final save = pendingSaves.readAll(estId).single;
      expect(save.clientRequestId, 'request-1');
      expect(save.totalCentavos, 47000);
      expect(save.discountCentavos, 8393);
      expect(save.discountType, DiscountType.twenty);
      expect(save.cashierName, cashierAna);

      // The camera's file goes when the cashier moves on; the copy stays.
      photo.deleteSync();
      expect(File(save.photoPath!).existsSync(), isTrue);

      final stored = await storedOnPhone();
      expect(stored, contains('request-1'));
      expect(stored, isNot(contains(validScId)));
    });

    test('keeps empty values and the reasons for the review', () async {
      backend.routes[post] = offline;
      await failToSave(
        draft(
          discount: null,
          type: null,
          reasons: const [ReviewReason.unclear],
        ),
      );
      final save = pendingSaves.readAll(estId).single;
      expect(save.totalCentavos, 47000);
      expect(save.discountCentavos, isNull);
      expect(save.discountType, isNull);
      expect(save.reviewReasons, [ReviewReason.unclear]);
    });

    test('is found again after a restart and after signing out, only for '
        'the same card and store', () async {
      backend.routes[post] = offline;
      await failToSave(draft());

      await AuthRepository(backend.client, storage).logout();
      final reopened = PendingSaveStore(storage);
      expect(await storage.readSessionToken(), isNull);
      expect(
        (await reopened.findForCard(estId, validScId))?.clientRequestId,
        'request-1',
      );
      expect(
        await reopened.findForCard(estId, ' ${validScId.toLowerCase()} '),
        isNotNull,
      );
      expect(await reopened.findForCard(estId, validPwdId), isNull);
      expect(await reopened.findForCard('est-other', validScId), isNull);
    });

    for (final (name, firstTry) in [
      ('the answer was lost', lostAnswer),
      ('the request never arrived', offline),
    ]) {
      test('finished later when $name: one record with its photo, nothing '
          'left waiting', () async {
        backend.routes[post] = firstTry;
        await failToSave(draft());
        photo.deleteSync();
        backend.routes.clear();

        final save = (await pendingSaves.findForCard(estId, validScId))!;
        final result = await repository.create(
          save.toDraft(Cardholder.fromJson(cardholderJson())),
        );

        expect(backend.transactions, hasLength(1));
        expect(result.reference, 'ALY-26-0000100');
        final requests = backend.requestsTo('POST', '/transactions');
        expect(requests, hasLength(2));
        expect(
          FakeBackend.bodyOf(requests.last),
          FakeBackend.bodyOf(requests.first),
        );
        expect(
          FakeBackend.photosOf(requests.last).single.length,
          samplePhoto.length,
        );
        expect(pendingSaves.readAll(estId), isEmpty);
        expect(File(save.photoPath!).existsSync(), isFalse);
      });
    }

    test('finished later without its photo: the record is returned when the '
        'server has it, and refused when it does not', () async {
      for (final (requestId, firstTry, recorded) in [
        ('request-1', lostAnswer, true),
        ('request-2', offline, false),
      ]) {
        backend.routes[post] = firstTry;
        await failToSave(draft(requestId: requestId));
        backend.routes.clear();
        final save = (await pendingSaves.findForCard(estId, validScId))!;
        File(save.photoPath!).deleteSync();

        final finish = repository.create(
          save.toDraft(Cardholder.fromJson(cardholderJson())),
        );
        if (recorded) {
          expect((await finish).reference, 'ALY-26-0000100');
        } else {
          await expectLater(finish, throwsA(isA<ApiException>()));
        }
        expect(backend.transactions, hasLength(1));
        expect(pendingSaves.readAll(estId), isEmpty);
      }
    });

    test('an entry of an older version of the app is skipped', () async {
      await storage.setJson('transactions.pendingSaves.$estId', [
        {
          'clientRequestId': 'request-old',
          'establishmentId': estId,
          'cardKey': 'key',
          'startedAt': '2026-12-01T04:00:00.000Z',
          'cashierName': cashierAna,
          'totalCentavos': 47000,
          'discountCentavos': 8393,
          'discountType': 'twenty',
          'itemCategories': ['medicine'],
          'receiptStatus': 'ok',
          'cashierCorrected': false,
        },
      ]);
      expect(pendingSaves.readAll(estId), isEmpty);
    });

    test('trying again with changed values keeps one entry and the time of '
        'the first try', () async {
      var now = DateTime.utc(2026, 12, 22, 4);
      final store = PendingSaveStore(storage, now: () => now);
      repository = TransactionRepository(
        backend.client,
        storage,
        store,
        readPhoto,
      );
      backend.routes[post] = offline;
      await failToSave(draft());
      final firstCopy = store.readAll(estId).single.photoPath!;
      now = now.add(const Duration(minutes: 5));
      await failToSave(draft());

      final save = store.readAll(estId).single;
      expect(save.startedAt, DateTime.utc(2026, 12, 22, 4));
      expect(save.photoPath, firstCopy);
      expect(File(firstCopy).existsSync(), isTrue);
    });

    test('a confirmed save leaves nothing behind', () async {
      await repository.create(draft());
      expect(pendingSaves.readAll(estId), isEmpty);
    });

    for (final (status, code, kept) in [
      (422, 'CARD_EXPIRED', false),
      (422, 'CARD_NOT_VALID', false),
      (409, 'DUPLICATE_RECEIPT', false),
      (400, 'IMAGE_REQUIRED', false),
      // Not proof that nothing was saved: the server gives these before it
      // looks for the clientRequestId, or without an answer about it.
      (400, 'VALIDATION_ERROR', true),
      (415, 'UNSUPPORTED_IMAGE', true),
      (500, 'INTERNAL', true),
      (401, 'TOKEN_EXPIRED', true),
      (404, 'NOT_FOUND', true),
    ]) {
      test('$status $code: ${kept ? 'kept' : 'not kept'}', () async {
        backend.routes[post] = (_) => jsonBody(status, errorJson(code));
        await failToSave(draft());
        expect(pendingSaves.readAll(estId), hasLength(kept ? 1 : 0));
      });
    }
  });
}

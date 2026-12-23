// Contract test: the app's real repositories against a running, seeded
// alalay-backend. Skipped in a plain `flutter test` run.
//
// It saves transactions, so use a LOCAL TEST DATABASE only (`npm run seed`,
// then `npm run dev`). Run, on one line:
//   flutter test test/contract
//     --dart-define=CONTRACT_API_BASE_URL=http://127.0.0.1:3000/v1
//     --dart-define=CONTRACT_STORE_PASSWORD=<SEED_ESTABLISHMENT_PASSWORD>
//
// Synthetic seed data only.
import 'dart:async';
import 'dart:io';

import 'package:capstone_alalay/core/network/api_client.dart';
import 'package:capstone_alalay/core/network/api_exception.dart';
import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/core/utils/uuid.dart';
import 'package:capstone_alalay/features/auth/data/auth_repository.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
import 'package:capstone_alalay/features/transactions/data/pending_save_store.dart';
import 'package:capstone_alalay/features/transactions/data/transaction_repository.dart';
import 'package:capstone_alalay/features/transactions/domain/discount_transaction.dart';
import 'package:capstone_alalay/features/transactions/domain/new_transaction.dart';
import 'package:capstone_alalay/features/verify/data/card_registry_repository.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:capstone_alalay/features/verify/domain/verification_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('CONTRACT_API_BASE_URL');
const storePassword = String.fromEnvironment('CONTRACT_STORE_PASSWORD');
const skip = base == '' || storePassword == ''
    ? 'Set CONTRACT_API_BASE_URL and CONTRACT_STORE_PASSWORD to run against '
          'a backend.'
    : null;

// Synthetic seed data (alalay-backend/scripts/seed.js).
const storeUsername = 'botika.demo';
const scId = 'SC-DEMO-0187-2041';
const noExpiryId = 'PWD-DEMO-2210-5566';
const inactiveId = 'SC-DEMO-3310-7781';
const revokedId = 'SC-DEMO-9960-5512';
const expiredId = 'SC-DEMO-8850-1029';
const notRegisteredId = 'SC-DEMO-0000-0000';

Matcher apiError(int status, String code) => throwsA(
  isA<ApiException>()
      .having((e) => e.statusCode, 'statusCode', status)
      .having((e) => e.code, 'code', code),
);

/// As large as a phone's receipt photo, so it is sent in many pieces. The
/// server looks only at the first bytes to tell what kind of file it is.
Uint8List photoBytes() {
  final bytes = Uint8List(1500 * 1024);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = (i * 31 + i ~/ 251) & 0xFF;
  }
  return bytes..setAll(0, const [0xFF, 0xD8, 0xFF, 0xE0]);
}

void main() {
  late Directory temp;
  late File photo;
  late SharedPreferences preferences;
  late LocalStorageService storage;
  late ProviderContainer c;
  late TransactionRepository repository;
  late String storeId;

  setUpAll(() async {
    if (skip != null) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // real HTTP to the local backend
    temp = await Directory.systemTemp.createTemp('alalay_contract_');
    photo = File('${temp.path}/camera.jpg')..writeAsBytesSync(photoBytes());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => temp.path,
        );
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    storage = LocalStorageService(preferences, const FlutterSecureStorage());
    c = ProviderContainer(
      overrides: [
        localStorageProvider.overrideWithValue(storage),
        apiClientProvider.overrideWith(
          (ref) => ApiClient.create(
            storage: storage,
            baseUrl: base,
            onUnauthorized: () => unawaited(
              ref.read(authSessionProvider.notifier).handleUnauthorized(),
            ),
          ),
        ),
      ],
    );
    await c
        .read(authSessionProvider.notifier)
        .login(
          username: storeUsername,
          password: storePassword,
          rememberMe: false,
        );
    storeId = c.read(authSessionProvider)!.establishment.id;
    repository = c.read(transactionRepositoryProvider);
  });

  tearDownAll(() async {
    if (skip != null) return;
    c.dispose();
    await temp.delete(recursive: true);
  });

  Future<VerificationResult> check(String idNumber) =>
      c.read(cardRegistryRepositoryProvider).verify(idNumber);

  Future<NewTransaction> draft({
    String? requestId,
    int? total = 47000,
    int? discount = 8393,
    DiscountType? type = DiscountType.twenty,
    List<ReviewReason> reasons = const [],
    Cardholder? cardholder,
    String? photoPath,
  }) async => NewTransaction(
    cardholder: cardholder ?? (await check(scId) as Valid).cardholder,
    establishmentId: storeId,
    cashierName: 'Contract Test Cashier',
    totalCentavos: total,
    discountCentavos: discount,
    discountType: type,
    itemCategories: type == null ? const [] : const [ItemCategory.medicine],
    reviewReasons: reasons,
    clientRequestId: requestId ?? newUuidV4(),
    receiptImagePath: photoPath ?? photo.path,
  );

  /// Loads a receipt photo the way the app shows it. Null when refused.
  Future<Uint8List?> loadPhoto(String path, {String? token}) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(
        Uri.parse(c.read(apiClientProvider).resolve(path)),
      );
      if (token != null) {
        request.headers.set('Authorization', 'Bearer $token');
      }
      final response = await request.close();
      final body = await consolidateHttpClientResponseBytes(response);
      return response.statusCode == 200 ? body : null;
    } finally {
      client.close(force: true);
    }
  }

  group('Store app and alalay-backend', skip: skip, () {
    test('the store signs in', () {
      final store = c.read(authSessionProvider)!.establishment;
      expect(store.name, 'Botika Demo');
      expect(store.branchCode, 'BOTIKA-DEMO-01');
    });

    test('card check: a valid card, and the reason when it is not', () async {
      final valid = (await check(scId) as Valid).cardholder;
      expect(valid.idNumber, scId);
      expect(valid.cardType, CardType.sc);
      expect(valid.displayName, 'SAMPLE Rosa Dela Cruz');
      expect(valid.expiryDate!.isAfter(DateTime.now()), isTrue);
      expect((await check(noExpiryId) as Valid).cardholder.expiryDate, isNull);

      for (final (idNumber, reason) in [
        (notRegisteredId, InvalidReason.notFound),
        (inactiveId, InvalidReason.inactive),
        (revokedId, InvalidReason.revoked),
        (expiredId, InvalidReason.expired),
        ('SC-12', InvalidReason.unreadable),
      ]) {
        final result = await check(idNumber) as Invalid;
        expect(result.reason, reason, reason: idNumber);
        expect(result.expiryDate != null, reason == InvalidReason.expired);
      }
    });

    test('a clear receipt: values, typed name and photo are saved in one '
        'request', () async {
      final saved = await repository.create(await draft());

      expect(saved.reference, matches(RegExp(r'^ALY-\d{2}-\d{7}$')));
      expect(saved.cashierName, 'Contract Test Cashier');
      expect(saved.cardholderId, 'SC-****-****-*041');
      expect((saved.totalCentavos, saved.discountCentavos), (47000, 8393));
      expect(saved.discountType, DiscountType.twenty);
      expect(saved.itemCategories, [ItemCategory.medicine]);
      expect(saved.receiptStatus, ReceiptStatus.ok);
      expect(saved.reviewReasons, isEmpty);

      final path = saved.receiptImageUrl!;
      final token = await storage.readSessionToken();
      expect(await loadPhoto(path, token: token), photoBytes());
      expect(await loadPhoto(path), isNull);
    });

    test('Save again: the same clientRequestId never makes a second record, '
        'also when the photo is gone', () async {
      final requestId = newUuidV4();
      final before = (await repository.fetchRecent(storeId)).items.length;
      final first = await repository.create(await draft(requestId: requestId));
      for (final path in [photo.path, '${temp.path}/gone.jpg']) {
        final again = await repository.create(
          await draft(requestId: requestId, photoPath: path),
        );
        expect(again.reference, first.reference);
      }
      final after = (await repository.fetchRecent(storeId)).items.length;
      expect(after, before + 1);
    });

    test('needs review: values that are empty or reported as wrong are not '
        'shown; a mixed receipt keeps its values', () async {
      final unclear = await repository.create(
        await draft(
          total: null,
          discount: null,
          type: null,
          reasons: [ReviewReason.unclear],
        ),
      );
      final wrong = await repository.create(
        await draft(reasons: [ReviewReason.wrongValues]),
      );
      final mixed = await repository.create(
        await draft(total: 200000, discount: 22500, type: DiscountType.mixed),
      );

      expect(unclear.reviewReasons, [ReviewReason.unclear]);
      expect(wrong.reviewReasons, [ReviewReason.wrongValues]);
      expect(mixed.reviewReasons, [ReviewReason.mixed]);
      for (final tx in [unclear, wrong, mixed]) {
        expect(tx.needsReview, isTrue);
        expect(tx.hasReceiptImage, isTrue);
      }
      for (final tx in [unclear, wrong]) {
        expect((tx.totalCentavos, tx.discountCentavos), (null, null));
        expect(tx.discountType, isNull);
      }
      expect((mixed.totalCentavos, mixed.discountCentavos), (200000, 22500));
    });

    test('nothing is saved without a photo or for a card that is not valid, '
        'and nothing waits on the phone', () async {
      final before = (await repository.fetchRecent(storeId)).items.length;
      Cardholder card(String idNumber) => Cardholder(
        idNumber: idNumber,
        cardType: CardType.sc,
        status: CardStatus.active,
      );

      await expectLater(
        repository.create(await draft(photoPath: '${temp.path}/gone.jpg')),
        apiError(400, 'IMAGE_REQUIRED'),
      );
      for (final (idNumber, code) in [
        (inactiveId, 'CARD_NOT_VALID'),
        (revokedId, 'CARD_NOT_VALID'),
        (notRegisteredId, 'CARD_NOT_VALID'),
        (expiredId, 'CARD_EXPIRED'),
      ]) {
        await expectLater(
          repository.create(await draft(cardholder: card(idNumber))),
          apiError(422, code),
        );
      }
      final after = (await repository.fetchRecent(storeId)).items.length;
      expect(after, before);
      expect(c.read(pendingSaveStoreProvider).readAll(storeId), isEmpty);
    });

    test('history and details; no full ID number stays on the phone', () async {
      final saved = await repository.create(await draft());
      final page = await repository.fetchRecent(storeId);
      expect(page.fromCache, isFalse);
      expect(page.items.first.reference, saved.reference);
      expect(page.items.where((t) => t.totalCentavos == null), isNotEmpty);

      final one = await repository.fetchOne(storeId, saved.reference);
      expect(one!.discountCentavos, 8393);
      expect(await repository.fetchOne(storeId, 'ALY-26-9999999'), isNull);

      final kept = [
        for (final key in preferences.getKeys()) preferences.get(key),
      ];
      expect('$kept', contains('SC-****-****-*041'));
      expect('$kept', isNot(contains(scId)));
      expect(c.read(pendingSaveStoreProvider).readAll(storeId), isEmpty);
    });

    // Last: it ends the session.
    test('a session the server does not accept signs the store out', () async {
      await storage.writeSessionToken('not-a-token');
      await expectLater(
        repository.fetchOne(storeId, 'ALY-26-9999999'),
        apiError(401, 'TOKEN_INVALID'),
      );
      await pumpEventQueue();
      expect(c.read(authSessionProvider), isNull);
    });
  });
}

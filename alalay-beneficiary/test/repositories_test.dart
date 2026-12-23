import 'dart:async';

import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/core/network/auth_interceptor.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/establishments/data/establishments_repository.dart';
import 'package:alalay_beneficiary/features/establishments/domain/business_type.dart';
import 'package:alalay_beneficiary/features/profile/data/profile_repository.dart';
import 'package:alalay_beneficiary/features/transactions/data/transactions_repository.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'helpers/test_app.dart' show sampleCard, samplePin;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorageService storage;
  late FakeAdapter adapter;
  late ApiClient api;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    storage = LocalStorageService(
      await SharedPreferences.getInstance(),
      const FlutterSecureStorage(),
    );
    adapter = FakeAdapter((o) => jsonBody(404, {}));
    // No retry interceptor: failures surface at once.
    api = ApiClient(
      Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
        ..httpClientAdapter = adapter,
    );
  });

  group('AuthRepository', () {
    Future<AuthRepository> activated() async {
      adapter.handler = (o) => jsonBody(201, activationJson());
      final repo = AuthRepository(api, storage);
      await repo.activate(idNumber: sampleCard, consent: true, pin: samplePin);
      return repo;
    }

    /// Everything the app keeps on the phone.
    Future<String> onPhone() async {
      final prefs = await SharedPreferences.getInstance();
      final secure = await const FlutterSecureStorage().readAll();
      return [
        for (final key in prefs.getKeys()) '$key=${prefs.get(key)}',
        ...secure.values,
      ].join('\n');
    }

    test('the card check sends only the ID number', () async {
      adapter.handler = (o) => noContent();
      await AuthRepository(api, storage).checkCard(sampleCard);
      final request = adapter.requests.single;
      expect(request.path, '/auth/activation/check');
      expect(request.data, {'idNumber': sampleCard});
    });

    test('activation sends the card, the consent and the PIN', () async {
      final repo = await activated();
      final request = adapter.requests.single;
      expect(request.path, '/auth/activation');
      expect(request.data, {
        'idNumber': sampleCard,
        'consent': true,
        'pin': samplePin,
      });
      expect(await storage.readSessionToken(), 'header.payload.signature');
      expect(
        ProfileRepository(api, storage).cachedProfile()?.value.barangay,
        'Batasan Hills',
      );
      expect((await repo.restore())?.pinDue(), isFalse);
    });

    test(
      'the PIN and the full ID number are never kept on the phone',
      () async {
        final repo = await activated();
        adapter.handler = (o) => noContent();
        await repo.enterPin(samplePin);
        final kept = await onPhone();
        expect(kept, contains('*041'));
        expect(kept, isNot(contains(samplePin)));
        expect(kept, isNot(contains(sampleCard)));
      },
    );

    test('a refused card keeps the error code and signs nobody in', () async {
      adapter.handler = (o) => errorBody(422, 'CARD_REVOKED');
      final repo = AuthRepository(api, storage);
      await expectLater(
        repo.activate(idNumber: sampleCard, consent: true, pin: samplePin),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'CARD_REVOKED'),
        ),
      );
      expect(await storage.readSessionToken(), isNull);
      expect(await repo.restore(), isNull);
    });

    test(
      'once due, the PIN stays due until the right one is entered',
      () async {
        final repo = await activated();
        await repo.markPinDue();
        expect((await repo.restore())?.pinDue(), isTrue);

        adapter.handler = (o) => errorBody(401, 'PIN_INVALID');
        await expectLater(
          repo.enterPin('000000'),
          throwsA(isA<ApiException>()),
        );
        expect((await repo.restore())?.pinDue(), isTrue);

        adapter.handler = (o) => noContent();
        await repo.enterPin(samplePin);
        expect(adapter.requests.last.path, '/beneficiary/pin');
        expect(adapter.requests.last.data, {'pin': samplePin});
        expect((await repo.restore())?.pinDue(), isFalse);
      },
    );

    test('signing out removes everything about the cardholder', () async {
      final repo = await activated();
      await storage.setString('settings.language', 'fil');
      await repo.signOut();
      expect(await onPhone(), 'settings.language=fil');
      expect(repo.signedOutReason, isNull);
    });

    test('the reason for signing out is still known after a restart', () async {
      final repo = await activated();
      await repo.signOut(SignedOutReason.otherPhone);
      expect(await storage.readSessionToken(), isNull);
      expect(ProfileRepository(api, storage).cachedProfile(), isNull);

      final restarted = AuthRepository(api, storage);
      expect(await restarted.restore(), isNull);
      expect(restarted.signedOutReason, SignedOutReason.otherPhone);

      await activated();
      expect(restarted.signedOutReason, isNull);
    });

    test('a session from the password version is removed', () async {
      // As the earlier version saved it, with its QR text and ID number.
      FlutterSecureStorage.setMockInitialValues({
        'auth.token': 'old.jwt.token',
        'card.qr': sampleCard,
        'login.rememberedId': sampleCard,
      });
      await storage.setJson('auth.session', {
        'user': {'id': '665f1c2b9a1e4b0012345670', 'role': 'cardholder'},
        'provisional': false,
        'expiresAt': '2099-01-01T00:00:00.000Z',
      });
      await storage.setJson('cache.profile', {'value': profileJson()});
      final repo = AuthRepository(api, storage);
      expect(await repo.restore(), isNull);
      expect(repo.signedOutReason, SignedOutReason.ended);
      expect(await onPhone(), 'auth.signedOut=ended');
    });

    test('an ID number kept after an older log out is removed', () async {
      FlutterSecureStorage.setMockInitialValues({
        'login.rememberedId': sampleCard,
      });
      final repo = AuthRepository(api, storage);
      expect(await repo.restore(), isNull);
      expect(await onPhone(), isEmpty);
    });
  });

  group('ProfileRepository', () {
    test('a malformed answer becomes an ApiException', () async {
      adapter.handler = (o) => jsonBody(200, {'weekStart': 'not a date'});
      await expectLater(
        ProfileRepository(api, storage).fetchBnpcUsage(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.server,
          ),
        ),
      );
    });

    test('bnpc usage is parsed and cached', () async {
      adapter.handler = (o) => jsonBody(200, bnpcWeekJson(used: 6250));
      final repo = ProfileRepository(api, storage);
      final fresh = await repo.fetchBnpcUsage();
      expect(fresh.value.remainingCentavos, 6250);
      expect(repo.cachedBnpcUsage()?.value.usedCentavos, 6250);
    });
  });

  group('TransactionsRepository', () {
    test('sends paging and Manila date filters', () async {
      adapter.handler = (o) => jsonBody(200, {
        'items': [transactionJson()],
        'page': 2,
        'limit': 20,
        'total': 21,
      });
      final page = await TransactionsRepository(api, storage).fetchPage(
        page: 2,
        filter: HistoryFilter(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 21),
        ),
      );
      expect(adapter.requests.single.queryParameters, {
        'page': 2,
        'limit': 20,
        'from': '2026-12-01',
        'to': '2026-12-21',
      });
      expect(page.items.single.reference, 'ALY-26-0000042');
      expect(page.hasMore, isFalse);
    });

    test('only the unfiltered first page is cached', () async {
      adapter.handler = (o) => jsonBody(200, {
        'items': [transactionJson()],
        'page': 1,
        'limit': 20,
        'total': 1,
      });
      final repo = TransactionsRepository(api, storage);
      await repo.fetchPage(
        page: 1,
        filter: HistoryFilter(from: DateTime(2026, 1, 1)),
      );
      expect(repo.cachedFirstPage(), isNull);
      await repo.fetchPage(page: 1);
      expect(
        repo.cachedFirstPage()?.value.items.single.id,
        '665f1c2b9a1e4b0012345678',
      );
    });
  });

  group('offline behaviour', () {
    ProviderContainer container() => ProviderContainer(
      // As in the app: no automatic retry by Riverpod.
      retry: (_, _) => null,
      overrides: [
        localStorageProvider.overrideWithValue(storage),
        apiClientProvider.overrideWithValue(api),
      ],
    );

    test(
      'cached profile shows at once and is marked stale when offline',
      () async {
        adapter.handler = (o) => jsonBody(201, activationJson());
        final c = container();
        addTearDown(c.dispose);
        await c
            .read(authSessionProvider.notifier)
            .activate(idNumber: sampleCard, consent: true, pin: samplePin);

        adapter.handler = offline;
        final first = await c.read(profileProvider.future);
        expect(first?.value.displayName, 'SAMPLE Rosa Dela Cruz');
        // Wait for the background refresh to fail.
        final stale = Completer<void>();
        final sub = c.listen(profileProvider, (_, next) {
          if (next.value?.isStale == true && !stale.isCompleted) {
            stale.complete();
          }
        }, fireImmediately: true);
        addTearDown(sub.close);
        await stale.future.timeout(const Duration(seconds: 5));
        final after = c.read(profileProvider).value;
        expect(after?.isStale, isTrue);
        expect(after?.error?.isConnectivity, isTrue);
      },
    );

    test('a wrong PIN is not reported as the end of the session', () async {
      final reported = <String?>[];
      final client = ApiClient(
        Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
          ..httpClientAdapter = adapter
          ..interceptors.add(
            AuthInterceptor(
              storage: storage,
              onAuthError: (e) => reported.add(e.code),
            ),
          ),
      );
      for (final (status, code) in [
        (401, 'PIN_INVALID'),
        (423, 'PIN_LOCKED'),
        (403, 'FORBIDDEN'),
        (401, 'TOKEN_INVALID'),
        (401, 'SIGNED_OUT_OTHER_PHONE'),
        (401, 'ACCOUNT_DEACTIVATED'),
        (403, 'PIN_REQUIRED'),
      ]) {
        adapter.handler = (o) => errorBody(status, code);
        await expectLater(
          client.get<Object>('/beneficiary/profile'),
          throwsA(isA<ApiException>()),
        );
      }
      expect(reported, [
        'TOKEN_INVALID',
        'SIGNED_OUT_OTHER_PHONE',
        'ACCOUNT_DEACTIVATED',
        'PIN_REQUIRED',
      ]);
    });
  });

  group('TransactionsRepository filters and totals', () {
    test('discount type and store type are sent to the server', () async {
      adapter.handler = (o) => jsonBody(200, pageJson([]));
      await TransactionsRepository(api, storage).fetchPage(
        page: 1,
        filter: const HistoryFilter(
          discountType: DiscountType.five,
          businessType: BusinessType.grocery,
        ),
      );
      expect(adapter.requests.single.queryParameters, {
        'page': 1,
        'limit': 20,
        'discountType': 'five',
        'businessType': 'grocery',
      });
    });

    test(
      'savings summary sends dates; only the all-time total is cached',
      () async {
        adapter.handler = (o) => jsonBody(200, savingsSummaryJson());
        final repo = TransactionsRepository(api, storage);

        await repo.fetchSavingsSummary(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 21),
        );
        expect(adapter.requests.last.path, '/beneficiary/savings-summary');
        expect(adapter.requests.last.queryParameters, {
          'from': '2026-12-01',
          'to': '2026-12-21',
        });
        expect(repo.cachedSavingsSummary(), isNull);

        final all = await repo.fetchSavingsSummary();
        expect(adapter.requests.last.queryParameters, isEmpty);
        expect(all.value.totalDiscountCentavos, 30010);
        expect(repo.cachedSavingsSummary()?.value.transactionCount, 2);
      },
    );

    test('recent transactions for Home ask for the configured count', () async {
      adapter.handler = (o) => jsonBody(200, pageJson([transactionJson()]));
      final repo = TransactionsRepository(api, storage);
      final recent = await repo.fetchRecent();
      expect(adapter.requests.single.queryParameters, {'page': 1, 'limit': 3});
      expect(recent.value.single.reference, 'ALY-26-0000042');
      expect(repo.cachedRecent()?.value, hasLength(1));
    });
  });

  group('EstablishmentsRepository', () {
    test('search and type go to the server', () async {
      adapter.handler = (o) => jsonBody(200, pageJson([establishmentJson()]));
      final page = await EstablishmentsRepository(api, storage).fetchPage(
        page: 1,
        filter: const EstablishmentsFilter(
          query: '  botika ',
          businessType: BusinessType.pharmacy,
        ),
      );
      final req = adapter.requests.single;
      expect(req.path, '/beneficiary/establishments');
      expect(req.queryParameters, {
        'page': 1,
        'limit': 20,
        'q': 'botika',
        'businessType': 'pharmacy',
      });
      expect(page.items.single.name, 'Botika Demo');
    });

    test('only the unfiltered first page is cached', () async {
      adapter.handler = (o) => jsonBody(200, pageJson([establishmentJson()]));
      final repo = EstablishmentsRepository(api, storage);
      await repo.fetchPage(
        page: 1,
        filter: const EstablishmentsFilter(query: 'x'),
      );
      expect(repo.cachedFirstPage(), isNull);
      await repo.fetchPage(page: 1);
      expect(repo.cachedFirstPage()?.value.items.single.branch, 'Commonwealth');
    });
  });
}

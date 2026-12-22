import 'dart:async';

import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/core/network/auth_interceptor.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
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
    test(
      'login normalizes the ID and stores token, session and profile',
      () async {
        adapter.handler = (o) => jsonBody(200, loginJson());
        final repo = AuthRepository(api, storage);
        await repo.login(idNumber: '  sc-demo-0187-2041 ', password: 'pw');

        final req = adapter.requests.single;
        expect(req.path, '/auth/beneficiary/login');
        expect(req.data, {'idNumber': 'SC-DEMO-0187-2041', 'password': 'pw'});
        expect(await storage.readSessionToken(), 'header.payload.signature');
        expect(
          ProfileRepository(api, storage).cachedProfile()?.value.barangay,
          'Batasan Hills',
        );
        final restored = await repo.restore();
        expect(restored?.user.role, 'cardholder');
      },
    );

    test('claim sends the birthdate as YYYY-MM-DD and the consent', () async {
      adapter.handler = (o) => jsonBody(201, loginJson());
      await AuthRepository(api, storage).claim(
        idNumber: 'SC-DEMO-0187-2041',
        birthdate: DateTime(1955, 3, 14),
        password: 'sample-pass-123',
        consent: true,
      );
      final req = adapter.requests.single;
      expect(req.path, '/auth/claim');
      expect(req.data, {
        'idNumber': 'SC-DEMO-0187-2041',
        'birthdate': '1955-03-14',
        'password': 'sample-pass-123',
        'consent': true,
      });
    });

    test('server errors keep their code', () async {
      adapter.handler = (o) => jsonBody(400, {
        'error': {'code': 'CLAIM_MISMATCH', 'message': 'No match.'},
      });
      await expectLater(
        AuthRepository(api, storage).claim(
          idNumber: 'SC-DEMO-0187-2041',
          birthdate: DateTime(1955, 3, 14),
          password: 'sample-pass-123',
          consent: true,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'CLAIM_MISMATCH'),
        ),
      );
      expect(await storage.readSessionToken(), isNull);
    });

    test('an expired saved session is dropped on start', () async {
      adapter.handler = (o) =>
          jsonBody(200, loginJson(expiresAt: '2026-01-01T00:00:00.000Z'));
      final repo = AuthRepository(api, storage);
      await repo.login(idNumber: 'SC-DEMO-0187-2041', password: 'pw');
      expect(await repo.restore(now: DateTime.utc(2026, 6, 1)), isNull);
      expect(await storage.readSessionToken(), isNull);
    });

    test('clear removes token, QR text and caches', () async {
      adapter.handler = (o) => switch (o.path) {
        '/auth/beneficiary/login' => jsonBody(200, loginJson()),
        _ => jsonBody(200, {'qrPayload': 'SC-DEMO-0187-2041'}),
      };
      final repo = AuthRepository(api, storage);
      await repo.login(idNumber: 'SC-DEMO-0187-2041', password: 'pw');
      await ProfileRepository(api, storage).fetchCardQr();
      await repo.clear();
      expect(await storage.readSessionToken(), isNull);
      expect(await storage.readCardQr(), isNull);
      expect(ProfileRepository(api, storage).cachedProfile(), isNull);
    });
  });

  group('ProfileRepository', () {
    test('card QR is fetched and kept in secure storage', () async {
      adapter.handler = (o) =>
          jsonBody(200, {'qrPayload': 'SC-DEMO-0187-2041'});
      final repo = ProfileRepository(api, storage);
      expect(await repo.fetchCardQr(), 'SC-DEMO-0187-2041');
      expect(adapter.requests.single.path, '/beneficiary/card-qr');
      expect(await repo.cachedCardQr(), 'SC-DEMO-0187-2041');
    });

    test('a malformed answer becomes an ApiException', () async {
      adapter.handler = (o) => jsonBody(200, {'qrPayload': ''});
      await expectLater(
        ProfileRepository(api, storage).fetchCardQr(),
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
        adapter.handler = (o) => jsonBody(200, loginJson());
        final c = container();
        addTearDown(c.dispose);
        await c
            .read(authSessionProvider.notifier)
            .login(idNumber: 'SC-DEMO-0187-2041', password: 'pw');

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

    test('the cached QR is used offline', () async {
      adapter.handler = (o) => switch (o.path) {
        '/auth/beneficiary/login' => jsonBody(200, loginJson()),
        _ => jsonBody(200, {'qrPayload': 'SC-DEMO-0187-2041'}),
      };
      final c = container();
      addTearDown(c.dispose);
      await c
          .read(authSessionProvider.notifier)
          .login(idNumber: 'SC-DEMO-0187-2041', password: 'pw');
      expect(await c.read(cardQrProvider.future), 'SC-DEMO-0187-2041');

      adapter.handler = offline;
      c.invalidate(cardQrProvider);
      expect(await c.read(cardQrProvider.future), 'SC-DEMO-0187-2041');
    });

    test('a session-ending 401 signs out; a wrong password does not', () async {
      var signOuts = 0;
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(storage: storage, onUnauthorized: () => signOuts++),
        );
      final client = ApiClient(dio);
      Future<void> call401(String code) async {
        adapter.handler = (o) => jsonBody(401, {
          'error': {'code': code, 'message': 'x'},
        });
        await expectLater(
          client.get<Object>('/beneficiary/profile'),
          throwsA(isA<ApiException>()),
        );
      }

      await call401('INVALID_CREDENTIALS');
      expect(signOuts, 0);
      await call401('TOKEN_EXPIRED');
      expect(signOuts, 1);
    });
  });

  group('remember me', () {
    test('keeps only the ID number, in secure storage', () async {
      adapter.handler = (o) => jsonBody(200, loginJson());
      final repo = AuthRepository(api, storage);
      await repo.login(
        idNumber: 'sc-demo-0187-2041',
        password: 'sample-pass-123',
        rememberId: true,
      );
      expect(await repo.rememberedIdNumber(), 'SC-DEMO-0187-2041');

      final secure = await const FlutterSecureStorage().readAll();
      expect(
        secure.values.any((v) => v.contains('sample-pass-123')),
        isFalse,
        reason: 'the password is never stored',
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs
            .getKeys()
            .map(prefs.get)
            .any((v) => '$v'.contains('sample-pass-123')),
        isFalse,
      );
    });

    test('stays after logout; unticking forgets it', () async {
      adapter.handler = (o) => jsonBody(200, loginJson());
      final repo = AuthRepository(api, storage);
      await repo.login(
        idNumber: 'SC-DEMO-0187-2041',
        password: 'pw',
        rememberId: true,
      );
      await repo.clear();
      expect(await repo.rememberedIdNumber(), 'SC-DEMO-0187-2041');

      await repo.login(
        idNumber: 'SC-DEMO-0187-2041',
        password: 'pw',
        rememberId: false,
      );
      expect(await repo.rememberedIdNumber(), isNull);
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

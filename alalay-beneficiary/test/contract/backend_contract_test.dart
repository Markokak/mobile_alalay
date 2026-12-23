// Contract test: the app's real repositories against a running, freshly
// seeded alalay-backend. Skipped in a plain `flutter test` run.
//
// Run (backend started with `npm run seed` then `npm run dev`):
//   flutter test test/contract --dart-define=CONTRACT_API_BASE_URL=http://127.0.0.1:3000/v1
//
// It claims seeded cards, so it needs a fresh seed each run (a second run
// gets ALREADY_CLAIMED). The cashier check also needs
// CONTRACT_ESTABLISHMENT_PASSWORD, the SEED_ESTABLISHMENT_PASSWORD from the
// backend's .env. Without CONTRACT_API_BASE_URL every test is skipped.
//
// Synthetic seed data only.
import 'dart:async';
import 'dart:io';

import 'package:alalay_beneficiary/core/config/app_config.dart';
import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/announcements/data/announcements_repository.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/profile/data/profile_repository.dart';
import 'package:alalay_beneficiary/features/profile/domain/card_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/cardholder_profile.dart';
import 'package:alalay_beneficiary/features/transactions/data/transactions_repository.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/core/utils/manila_time.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('CONTRACT_API_BASE_URL');
const establishmentPassword = String.fromEnvironment(
  'CONTRACT_ESTABLISHMENT_PASSWORD',
);
const skip = base == ''
    ? 'Set --dart-define=CONTRACT_API_BASE_URL to run against a backend.'
    : null;

// Synthetic seed cards (alalay-backend/scripts/seed.js).
const scId = 'SC-DEMO-0187-2041';
final scBirthdate = DateTime(1955, 3, 14);
const pwdId = 'PWD-DEMO-2210-5566';
final pwdBirthdate = DateTime(1985, 2, 14);
const inactiveId = 'SC-DEMO-3310-7781';
const password = 'contract-pass-123';

TypeMatcher<ApiException> apiError(int status, String code) =>
    isA<ApiException>()
        .having((e) => e.statusCode, 'statusCode', status)
        .having((e) => e.code, 'code', code);

void main() {
  late LocalStorageService storage;
  late ProviderContainer c;

  Future<ProviderContainer> freshContainer() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    storage = LocalStorageService(
      await SharedPreferences.getInstance(),
      const FlutterSecureStorage(),
    );
    return ProviderContainer(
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
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // real HTTP to the local backend
    c = await freshContainer();
  });

  tearDownAll(() => c.dispose());

  group('Senior Citizen card', skip: skip, () {
    test('claim: wrong birthdate and an inactive card get the same '
        'CLAIM_MISMATCH, and nothing is stored', () async {
      final auth = c.read(authSessionProvider.notifier);
      await expectLater(
        auth.claim(
          idNumber: scId,
          birthdate: DateTime(1955, 3, 15),
          password: password,
          consent: true,
        ),
        throwsA(apiError(400, 'CLAIM_MISMATCH')),
      );
      await expectLater(
        auth.claim(
          idNumber: inactiveId,
          birthdate: DateTime(1960, 1, 1),
          password: password,
          consent: true,
        ),
        throwsA(apiError(400, 'CLAIM_MISMATCH')),
      );
      expect(c.read(authSessionProvider), isNull);
      expect(await storage.readSessionToken(), isNull);
    });

    test('claim: right details sign in and store the session', () async {
      // Lower case and spaces on purpose: the app normalizes the ID.
      await c
          .read(authSessionProvider.notifier)
          .claim(
            idNumber: ' sc-demo-0187-2041 ',
            birthdate: scBirthdate,
            password: password,
            consent: true,
          );
      final session = c.read(authSessionProvider)!;
      expect(session.user.role, 'cardholder');
      expect(session.provisional, isFalse);
      expect(session.expiresAt!.isAfter(DateTime.now()), isTrue);
      expect(await storage.readSessionToken(), isNotEmpty);

      final cached = c.read(profileRepositoryProvider).cachedProfile()!;
      expect(cached.value.idNumberMasked, isNot(contains('0187')));
    });

    test('claim again: ALREADY_CLAIMED', () async {
      await expectLater(
        c
            .read(authRepositoryProvider)
            .claim(
              idNumber: scId,
              birthdate: scBirthdate,
              password: password,
              consent: true,
            ),
        throwsA(apiError(409, 'ALREADY_CLAIMED')),
      );
    });

    test(
      'login: wrong password does not end anything; right one signs in',
      () async {
        await c.read(authSessionProvider.notifier).logout();
        expect(await storage.readSessionToken(), isNull);

        await expectLater(
          c
              .read(authSessionProvider.notifier)
              .login(idNumber: scId, password: 'not-the-password'),
          throwsA(
            apiError(
              401,
              'INVALID_CREDENTIALS',
            ).having((e) => e.endsSession, 'endsSession', false),
          ),
        );
        await c
            .read(authSessionProvider.notifier)
            .login(idNumber: scId, password: password);
        expect(c.read(authSessionProvider), isNotNull);
      },
    );

    test('profile: masked ID, card type, barangay only', () async {
      final profile =
          (await c.read(profileRepositoryProvider).fetchProfile()).value;
      expect(profile.cardType, CardType.sc);
      expect(profile.displayName, 'SAMPLE Rosa Dela Cruz');
      expect(profile.barangay, 'Batasan Hills');
      expect(profile.status, CardStatus.active);
      expect(profile.claimedAt, isNotNull);
      expect(profile.idNumberMasked, startsWith('SC-'));
      expect(profile.idNumberMasked, isNot(contains('0187')));
      expect(profile.idNumberMasked, endsWith('041'));
    });

    test(
      'bnpc-usage: a Manila Monday-to-Monday week and the server cap',
      () async {
        final week =
            (await c.read(profileRepositoryProvider).fetchBnpcUsage()).value;
        final start = ManilaTime.wallClock(week.weekStart);
        expect(start.weekday, DateTime.monday);
        expect((start.hour, start.minute), (0, 0));
        expect(
          week.weekEnd.difference(week.weekStart),
          const Duration(days: 7),
        );
        final now = DateTime.now();
        expect(week.weekStart.isAfter(now), isFalse);
        expect(week.weekEnd.isAfter(now), isTrue);
        // The cap comes from the server; the app's fallback matches it today.
        expect(week.capCentavos, AppConfig.bnpcWeeklyCapDiscountCentavos);
        expect(week.usedCentavos, greaterThanOrEqualTo(0));
        expect(
          week.remainingCentavos,
          (week.capCentavos - week.usedCentavos).clamp(0, week.capCentavos),
        );

        final profile =
            (await c.read(profileRepositoryProvider).fetchProfile()).value;
        expect(profile.bnpcWeek?.usedCentavos, week.usedCentavos);
      },
    );

    test('transactions: paging, date filter and field shapes', () async {
      final repo = c.read(transactionsRepositoryProvider);
      final all = await repo.fetchPage(page: 1, limit: 100);
      expect(all.total, greaterThan(0));
      expect(all.items, hasLength(all.total));
      for (final t in all.items) {
        expect(t.cardType, CardType.sc);
        expect(t.reference, isNotEmpty);
        final (total, discount) = (t.totalCentavos, t.discountCentavos);
        if (total == null || discount == null) {
          // Only a receipt that staff still have to check has no amounts.
          expect(t.receiptStatus, ReceiptStatus.needsReview);
        } else {
          expect(discount, lessThanOrEqualTo(total));
        }
      }
      final times = all.items.map((t) => t.createdAt).toList();
      final sorted = [...times]..sort((a, b) => b.compareTo(a));
      expect(times, sorted, reason: 'newest first');

      // Paging with a small page size gives the same items, no repeats.
      final ids = <String>[];
      for (var page = 1; ; page++) {
        final p = await repo.fetchPage(page: page, limit: 2);
        ids.addAll(p.items.map((t) => t.id));
        if (p.items.length < 2) break;
      }
      expect(ids, all.items.map((t) => t.id).toList());

      // A one-day filter on the newest item's Manila day includes it.
      final day = ManilaTime.day(all.items.first.createdAt);
      final oneDay = await repo.fetchPage(
        page: 1,
        filter: HistoryFilter(from: day, to: day),
      );
      expect(oneDay.items.map((t) => t.id), contains(all.items.first.id));
      for (final t in oneDay.items) {
        expect(ManilaTime.day(t.createdAt), day);
      }

      final none = await repo.fetchPage(
        page: 1,
        filter: HistoryFilter(from: DateTime(2000), to: DateTime(2000, 1, 31)),
      );
      expect(none.items, isEmpty);
      expect(none.total, 0);
    });

    test('announcements: SC sees SC and all, not the PWD one', () async {
      final page = await c
          .read(announcementsRepositoryProvider)
          .fetchPage(page: 1);
      expect(page.items, isNotEmpty);
      expect(
        page.items.map((a) => a.targetCardType),
        everyElement(isIn(['all', 'sc'])),
      );
    });

    test('card-qr: the raw ID, kept in secure storage', () async {
      final qr = await c.read(profileRepositoryProvider).fetchCardQr();
      expect(qr, scId);
      expect(await storage.readCardQr(), scId);
      expect(AppConfig.idNumberRegExp.hasMatch(qr), isTrue);
    });

    test('a session-ending 401 signs the holder out', () async {
      await storage.writeSessionToken('not-a-real-token');
      await expectLater(
        c.read(profileRepositoryProvider).fetchProfile(),
        throwsA(
          apiError(
            401,
            'TOKEN_INVALID',
          ).having((e) => e.endsSession, 'endsSession', true),
        ),
      );
      await pumpEventQueue();
      expect(c.read(authSessionProvider), isNull);
      expect(await storage.readSessionToken(), isNull);
      expect(await storage.readCardQr(), isNull);
    });
  });

  group(
    'cashier side',
    skip:
        skip ??
        (establishmentPassword == ''
            ? 'Set --dart-define=CONTRACT_ESTABLISHMENT_PASSWORD.'
            : null),
    () {
      test('the QR text from card-qr is accepted by /cards/verify', () async {
        final container = await freshContainer();
        addTearDown(container.dispose);
        await container
            .read(authSessionProvider.notifier)
            .login(idNumber: scId, password: password);
        final qr = await container
            .read(profileRepositoryProvider)
            .fetchCardQr();

        final dio = Dio(BaseOptions(baseUrl: base));
        final login = await dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'username': 'botika.demo', 'password': establishmentPassword},
        );
        final verify = await dio.get<Map<String, dynamic>>(
          '/cards/verify/${Uri.encodeComponent(qr)}',
          options: Options(
            headers: {'Authorization': 'Bearer ${login.data!['token']}'},
          ),
        );
        expect(verify.data!['result'], 'valid');
        expect(verify.data!['cardholder']['idNumber'], scId);
      });
    },
  );

  group('PWD card', skip: skip, () {
    test('claim, profile, and PWD announcements for the barangay', () async {
      final container = await freshContainer();
      addTearDown(container.dispose);
      await container
          .read(authSessionProvider.notifier)
          .claim(
            idNumber: pwdId,
            birthdate: pwdBirthdate,
            password: password,
            consent: true,
          );
      final profile =
          (await container.read(profileRepositoryProvider).fetchProfile())
              .value;
      expect(profile.cardType, CardType.pwd);
      expect(profile.barangay, 'Bagong Silangan');
      expect(profile.idNumberMasked, startsWith('PWD-'));
      expect(profile.idNumberMasked, isNot(contains('2210')));

      final news = await container
          .read(announcementsRepositoryProvider)
          .fetchPage(page: 1);
      expect(
        news.items.map((a) => a.targetCardType),
        everyElement(isIn(['all', 'pwd'])),
      );
      expect(news.items.map((a) => a.targetCardType), contains('pwd'));

      expect(
        await container.read(profileRepositoryProvider).fetchCardQr(),
        pwdId,
      );
      final week =
          (await container.read(profileRepositoryProvider).fetchBnpcUsage())
              .value;
      expect(week.capCentavos, greaterThan(0));
    });
  });
}

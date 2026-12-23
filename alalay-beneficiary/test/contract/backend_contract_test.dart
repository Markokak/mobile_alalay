// Contract test: the app's real repositories against a running, seeded
// alalay-backend. Skipped in a plain `flutter test` run.
//
// Run (backend started with `npm run seed` then `npm run dev`, on a local
// test database):
//   flutter test test/contract --dart-define=CONTRACT_API_BASE_URL=http://127.0.0.1:3000/v1
//
// It activates two sample cards, so a phone that uses one of them is signed
// out. Without CONTRACT_API_BASE_URL every test is skipped.
//
// Synthetic seed data only.
import 'dart:async';
import 'dart:io';

import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/announcements/data/announcements_repository.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/profile/data/profile_repository.dart';
import 'package:alalay_beneficiary/features/profile/domain/card_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/cardholder_profile.dart';
import 'package:alalay_beneficiary/features/transactions/data/transactions_repository.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/core/utils/manila_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('CONTRACT_API_BASE_URL');
const skip = base == ''
    ? 'Set --dart-define=CONTRACT_API_BASE_URL to run against a backend.'
    : null;

// Synthetic seed cards (alalay-backend/scripts/seed.js).
const scId = 'SC-DEMO-0187-2041';
const pwdId = 'PWD-DEMO-2210-5566';
const inactiveId = 'SC-DEMO-3310-7781';
const revokedId = 'SC-DEMO-9960-5512';
const notRegisteredId = 'SC-DEMO-0000-0000';
const pin = '482915';

TypeMatcher<ApiException> apiError(int status, String code) =>
    isA<ApiException>()
        .having((e) => e.statusCode, 'statusCode', status)
        .having((e) => e.code, 'code', code);

void main() {
  late LocalStorageService storage;
  late ProviderContainer c;

  /// A phone with nothing on it. Only one at a time: they share the storage.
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
            onAuthError: (e) => unawaited(
              ref.read(authSessionProvider.notifier).handleAuthError(e),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> activate(ProviderContainer container, String idNumber) =>
      container
          .read(authSessionProvider.notifier)
          .activate(idNumber: idNumber, consent: true, pin: pin);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // real HTTP to the local backend
    c = await freshContainer();
  });

  tearDownAll(() => c.dispose());

  group('Senior Citizen card', skip: skip, () {
    test('a card that cannot be used is refused in both steps, and nothing '
        'is stored', () async {
      final repo = c.read(authRepositoryProvider);
      for (final (idNumber, code) in [
        (inactiveId, 'CARD_INACTIVE'),
        (revokedId, 'CARD_REVOKED'),
        (notRegisteredId, 'CARD_NOT_REGISTERED'),
      ]) {
        final refused = throwsA(apiError(422, code));
        await expectLater(repo.checkCard(idNumber), refused);
        await expectLater(activate(c, idNumber), refused);
      }
      expect(c.read(authSessionProvider), isNull);
      expect(await storage.readSessionToken(), isNull);
    });

    test('activation needs the consent and a 6-digit PIN', () async {
      final auth = c.read(authSessionProvider.notifier);
      final refused = throwsA(apiError(400, 'VALIDATION_ERROR'));
      await expectLater(
        auth.activate(idNumber: scId, consent: false, pin: pin),
        refused,
      );
      await expectLater(
        auth.activate(idNumber: scId, consent: true, pin: '12345'),
        refused,
      );
    });

    test(
      'activation: the card is accepted and the phone is signed in',
      () async {
        await c.read(authRepositoryProvider).checkCard(scId);
        await activate(c, scId);
        expect(c.read(authSessionProvider)!.pinDue(), isFalse);
        expect(await storage.readSessionToken(), isNotEmpty);

        final cached = c.read(profileRepositoryProvider).cachedProfile()!;
        expect(cached.value.idNumberMasked, isNot(contains('0187')));
      },
    );

    test(
      'a wrong PIN does not end anything; the right one is accepted',
      () async {
        final auth = c.read(authSessionProvider.notifier);
        await expectLater(
          auth.enterPin('000000'),
          throwsA(
            apiError(401, 'PIN_INVALID')
                .having((e) => e.endsSession, 'endsSession', false)
                .having(
                  (e) => e.details?['attemptsRemaining'],
                  'attemptsRemaining',
                  4,
                ),
          ),
        );
        expect(c.read(authSessionProvider), isNotNull);
        await auth.enterPin(pin);
        expect(c.read(authSessionProvider)!.pinDue(), isFalse);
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
        // JAO 24-02: PHP 125.00 of 5% discount per week.
        expect(week.capCentavos, 12500);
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

    test('activating on another phone signs out this one', () async {
      final token = (await storage.readSessionToken())!;
      final other = await freshContainer();
      addTearDown(other.dispose);
      await activate(other, scId);
      await other.read(profileRepositoryProvider).fetchProfile();

      // Back to the first phone.
      await storage.writeSessionToken(token);
      await expectLater(
        c.read(profileRepositoryProvider).fetchProfile(),
        throwsA(apiError(401, 'SIGNED_OUT_OTHER_PHONE')),
      );
      await pumpEventQueue();
      expect(c.read(authSessionProvider), isNull);
      expect(await storage.readSessionToken(), isNull);
      expect(
        c.read(authRepositoryProvider).signedOutReason,
        SignedOutReason.otherPhone,
      );
    });
  });

  group('PWD card', skip: skip, () {
    test(
      'activation, profile, and PWD announcements for the barangay',
      () async {
        final container = await freshContainer();
        addTearDown(container.dispose);
        await activate(container, pwdId);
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

        final week =
            (await container.read(profileRepositoryProvider).fetchBnpcUsage())
                .value;
        expect(week.capCentavos, greaterThan(0));
      },
    );
  });
}

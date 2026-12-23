import 'dart:math' as math;

import 'package:alalay_beneficiary/core/config/app_config.dart';
import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/establishments/domain/business_type.dart';
import 'package:alalay_beneficiary/features/transactions/data/transactions_repository.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/features/transactions/presentation/history_screen.dart';
import 'package:alalay_beneficiary/l10n/l10n.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = lookupAppLocalizations(const Locale('en'));

  BeneficiaryTransaction tx({
    String reference = 'ALY-26-0000042',
    String storeName = 'Botika Demo',
    String branch = 'Commonwealth',
  }) => BeneficiaryTransaction.fromJson(
    transactionJson(reference: reference, storeName: storeName, branch: branch),
  );

  group('HistoryFilter', () {
    test('counts the filters that are on', () {
      expect(const HistoryFilter().activeCount, 0);
      expect(const HistoryFilter().isEmpty, isTrue);
      final f = const HistoryFilter()
          .withDates(DateTime(2026, 12, 1), DateTime(2026, 12, 21))
          .withDiscountType(DiscountType.twenty)
          .withBusinessType(BusinessType.pharmacy);
      expect(f.activeCount, 3);
      expect(f.hasDates, isTrue);
      expect(f.withDates(null, null).activeCount, 2);
    });

    test('sends every server filter as a query value', () {
      final f = HistoryFilter(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 21),
        discountType: DiscountType.mixed,
        businessType: BusinessType.restaurant,
      );
      expect(f.toQuery(), {
        'from': '2026-12-01',
        'to': '2026-12-21',
        'discountType': 'mixed',
        'businessType': 'restaurant',
      });
      expect(const HistoryFilter().toQuery(), isEmpty);
    });

    test('equal filters are equal, so the list is not reloaded', () {
      expect(
        HistoryFilter(from: DateTime(2026, 1, 1)),
        HistoryFilter(from: DateTime(2026, 1, 1)),
      );
      expect(
        const HistoryFilter(discountType: DiscountType.five),
        isNot(const HistoryFilter(discountType: DiscountType.twenty)),
      );
    });
  });

  group('HistorySearch (on the phone)', () {
    final items = [
      tx(),
      tx(
        reference: 'ALY-26-0000043',
        storeName: 'Grocery Demo',
        branch: 'Fairview',
      ),
      tx(
        reference: 'ALY-26-0000044',
        storeName: 'Botika Demo',
        branch: 'Cubao',
      ),
    ];

    test('matches store name, branch and reference in any case', () {
      expect(const HistorySearch(query: 'grocery').apply(items), hasLength(1));
      expect(const HistorySearch(query: 'CUBAO').apply(items), hasLength(1));
      expect(
        const HistorySearch(query: 'aly-26-0000043')
            .apply(items)
            .single
            .reference,
        'ALY-26-0000043',
      );
      expect(const HistorySearch(query: 'botika').apply(items), hasLength(2));
      expect(const HistorySearch(query: 'none').apply(items), isEmpty);
    });

    test('the store filter tells branches apart', () {
      final cubao = items[2].establishment!.key;
      final search = HistorySearch(storeKey: cubao);
      expect(search.apply(items).single.reference, 'ALY-26-0000044');
      expect(search.activeCount, 1);
      expect(HistorySearch(query: 'botika', storeKey: cubao).activeCount, 2);
    });

    test('a blank search keeps the list as it is', () {
      const search = HistorySearch(query: '   ');
      expect(search.isActive, isFalse);
      expect(identical(search.apply(items), items), isTrue);
    });

    test('store labels come from the key', () {
      expect(storeLabel(items[2].establishment!.key), 'Botika Demo · Cubao');
      expect(storeLabel('Shop\u0000'), 'Shop');
    });
  });

  group('the total says which filters it leaves out', () {
    final dates = HistoryFilter(
      from: DateTime(2026, 12, 1),
      to: DateTime(2026, 12, 21),
    );

    test('no note when the total covers every filter on', () {
      const none = HistorySearch();
      expect(historyTotalNote(en, const HistoryFilter(), none), isNull);
      expect(historyTotalNote(en, dates, none), isNull);
      expect(
        historyTotalNote(en, dates.withDiscountType(DiscountType.five), none),
        isNull,
      );
    });

    test('store type, search and store are named as left out', () {
      const none = HistorySearch();
      expect(
        historyTotalNote(
          en,
          const HistoryFilter(businessType: BusinessType.grocery),
          none,
        ),
        en.historyTotalNoteAll,
      );
      expect(
        historyTotalNote(
          en,
          dates.withBusinessType(BusinessType.grocery),
          none,
        ),
        en.historyTotalNoteDates,
      );
      expect(
        historyTotalNote(
          en,
          const HistoryFilter(discountType: DiscountType.twenty),
          const HistorySearch(query: 'botika'),
        ),
        en.historyTotalNoteType,
      );
      expect(
        historyTotalNote(
          en,
          dates.withDiscountType(DiscountType.twenty),
          const HistorySearch(storeKey: 'Botika Demo\u0000Cubao'),
        ),
        en.historyTotalNoteDatesAndType,
      );
    });
  });

  group('loading the whole history for search', () {
    late FakeAdapter adapter;
    late ProviderContainer container;

    Future<void> start(int total) async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      final storage = LocalStorageService(
        await SharedPreferences.getInstance(),
        const FlutterSecureStorage(),
      );
      adapter = FakeAdapter((o) {
        final page = o.queryParameters['page'] as int;
        final limit = o.queryParameters['limit'] as int;
        final first = (page - 1) * limit;
        final last = math.min(first + limit, total);
        return jsonBody(
          200,
          pageJson(
            [
              for (var i = first; i < last; i++)
                transactionJson(id: 'tx$i', reference: 'ALY-26-$i'),
            ],
            page: page,
            limit: limit,
            total: total,
          ),
        );
      });
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(
            ApiClient(
              Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
                ..httpClientAdapter = adapter,
            ),
          ),
          initialSessionProvider.overrideWithValue(
            AuthSession(pinDueAt: DateTime.utc(2099)),
          ),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(historyProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(historyProvider.future);
    }

    test('loads every page at the search page size', () async {
      await start(250);
      expect(container.read(historyProvider).value!.items, hasLength(20));

      await container.read(historyProvider.notifier).loadAllForSearch();
      final state = container.read(historyProvider).value!;
      expect(state.items, hasLength(250));
      expect(state.hasMore, isFalse);
      expect(
        adapter.requests.skip(1).map((r) => r.queryParameters['limit']),
        everyElement(AppConfig.historySearchPageSize),
      );
      expect(adapter.requests, hasLength(1 + 3));
    });

    test('stops at the configured maximum', () async {
      await start(5000);
      await container.read(historyProvider.notifier).loadAllForSearch();
      final state = container.read(historyProvider).value!;
      expect(state.items, hasLength(AppConfig.historySearchMaxItems));
      expect(
        state.hasMore,
        isTrue,
        reason: 'the screen says the search is capped',
      );
    });
  });
}

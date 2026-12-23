import 'package:capstone_alalay/core/widgets/photo_zoom_dialog.dart';
import 'package:capstone_alalay/features/transactions/presentation/widgets/receipt_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/samples.dart';
import '../helpers/test_app.dart';

Future<ProviderContainer> openHistory(
  WidgetTester tester, {
  List<Map<String, dynamic>>? history,
}) async {
  final backend = FakeBackend()..transactions = history ?? sampleHistory();
  final container = await pumpApp(tester, backend: backend);
  routerOf(container).go('/transactions');
  await settle(tester);
  return container;
}

/// Opens the picker whose label is [label] and chooses [option].
Future<void> pick(WidgetTester tester, String label, String option) async {
  // May sit just above the visible part of the list; tapOn scrolls to it.
  await tapOn(
    tester,
    find.bySemanticsLabel(RegExp('^$label: '), skipOffstage: false),
  );
  await tapOn(
    tester,
    find.descendant(of: find.byType(BottomSheet), matching: find.text(option)),
  );
}

void main() {
  group('Transactions (FR-25)', () {
    testWidgets('Receipts: OR number only when the receipt has one', (
      tester,
    ) async {
      await openHistory(tester);

      expect(find.text('Receipts'), findsOneWidget);
      expect(find.text('Discount History'), findsOneWidget);
      // The record without a photo is not a receipt.
      expect(find.text('3 receipts'), findsOneWidget);
      await scrollToEnd(tester);
      expect(find.textContaining('ALY-26-0000014'), findsNothing);
      expect(find.textContaining('OR\u00a055501'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\bOR\s')), findsOneWidget);
      expect(find.text('Needs review'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Discount History: card type, status and Manila dates', (
      tester,
    ) async {
      await openHistory(tester);
      await tapOn(tester, find.text('Discount History'));
      expect(find.text('4 transactions'), findsOneWidget);
      // Grouped by the Manila day.
      expect(find.text('Today'), findsOneWidget);
      await scrollTo(tester, find.text('Yesterday'));
      expect(find.text('Yesterday'), findsOneWidget);
      await scrollToTop(tester);

      await pick(tester, 'Card type', 'Person with Disability');
      expect(find.text('1 transaction'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000012'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000011'), findsNothing);
      await pick(tester, 'Card type', 'All');

      // The existing status filter stays.
      await pick(tester, 'Status', 'Needs review');
      expect(find.text('1 transaction'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000012'), findsOneWidget);
      await pick(tester, 'Status', 'All');

      // 00:30 in Manila counts as today though it is 21 Dec in UTC.
      await pick(tester, 'Date range', 'Today');
      expect(find.text('2 transactions'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000013'), findsNothing);

      await pick(tester, 'Status', 'Recorded');
      await pick(tester, 'Card type', 'Person with Disability');
      expect(
        find.text('No transactions match the search or filters.'),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Clear filters'));
      expect(find.text('4 transactions'), findsOneWidget);
    });

    testWidgets('search finds a record by its reference', (tester) async {
      await openHistory(tester);
      await tapOn(tester, find.text('Discount History'));
      await tester.enterText(find.byType(TextField), '0000013');
      await settle(tester);
      expect(find.text('1 transaction'), findsOneWidget);
    });

    testWidgets('details show categories, discount type and status, then '
        'the real receipt photo', (tester) async {
      final container = await openHistory(tester);
      await tapOn(tester, find.text('Discount History'));
      await tapOn(tester, find.textContaining('ALY-26-0000012'));

      expect(locationOf(container), '/transactions/ALY-26-0000012');
      expect(find.text('Transaction details'), findsOneWidget);
      expect(find.text('Item categories'), findsOneWidget);
      expect(find.textContaining('Medicine'), findsOneWidget);
      expect(find.text('Discount type'), findsOneWidget);
      expect(find.text('20% and 5%'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Needs review'), findsWidgets);
      expect(
        find.textContaining('This receipt has both 5% and 20% discounts.'),
        findsOneWidget,
      );
      expect(find.text('₱2,000.00'), findsOneWidget);
      expect(find.text('PWD-****-****-*042'), findsOneWidget);
      // No OR number on this record, so no OR row.
      expect(find.text('OR number'), findsNothing);

      await tapOn(tester, find.text('View receipt photo'));
      expect(locationOf(container), '/transactions/ALY-26-0000012/receipt');
      expect(find.text('Digital receipt'), findsOneWidget);
      expect(find.byType(ReceiptPhoto), findsOneWidget);
      expect(
        tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).path,
        photoUrl('ALY-26-0000012'),
      );
      await scrollToEnd(tester);
      expect(find.text('Linked transaction'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000012'), findsWidgets);
    });

    testWidgets('receipts without amounts: "For review", left out of the '
        'day totals', (tester) async {
      final container = await openHistory(
        tester,
        history: [
          transactionJson(
            reference: 'ALY-26-0000031',
            createdAt: '2026-12-22T03:00:00.000Z',
            discountCentavos: 5000,
          ),
          unconfirmedJson(
            reference: 'ALY-26-0000032',
            createdAt: '2026-12-22T02:00:00.000Z',
          ),
          unconfirmedJson(
            reference: 'ALY-26-0000033',
            createdAt: '2026-12-21T02:00:00.000Z',
            reason: 'wrongValues',
          ),
        ],
      );
      await tapOn(tester, find.text('Discount History'));

      expect(find.text('₱50.00 discounts'), findsOneWidget);
      expect(
        find.text('1 receipt for review is not in this total.'),
        findsOneWidget,
      );
      await scrollTo(tester, find.textContaining('ALY-26-0000033'));
      expect(find.text('Yesterday'), findsOneWidget);
      // No total for a day with nothing to add up, and no zero.
      expect(find.textContaining('₱0.00'), findsNothing);
      expect(find.text('For review'), findsWidgets);

      await tapOn(tester, find.textContaining('ALY-26-0000033'));
      expect(locationOf(container), '/transactions/ALY-26-0000033');
      expect(
        find.text(
          'The cashier reported that the values were read wrong. '
          'The review team will check this record against the photo.',
        ),
        findsOneWidget,
      );
      // Purchase amount, discount, discount type and item categories.
      expect(find.text('For review'), findsNWidgets(4));
      expect(find.textContaining('₱'), findsNothing);
      expect(find.text('View receipt photo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no connection and nothing saved: says so, not an empty '
        'list', (tester) async {
      final backend = FakeBackend()..transactions = sampleHistory();
      backend.routes['GET /transactions'] = offline;
      final container = await pumpApp(tester, backend: backend);
      routerOf(container).go('/transactions');
      await settle(tester);

      expect(find.text('You are offline'), findsOneWidget);
      expect(find.text('No receipt photos yet.'), findsNothing);

      backend.routes.clear();
      await tapOn(tester, find.text('Try again'));
      expect(find.text('3 receipts'), findsOneWidget);
    });

    testWidgets('details: no connection is not "not found"', (tester) async {
      const reference = 'ALY-26-0000012';
      final backend = FakeBackend()..transactions = sampleHistory();
      backend.routes['GET /transactions'] = offline;
      backend.routes['GET /transactions/$reference'] = offline;
      final container = await pumpApp(tester, backend: backend);
      routerOf(container).go('/transactions/$reference');
      await settle(tester);

      expect(find.text('You are offline'), findsOneWidget);
      expect(find.text('Transaction not found'), findsNothing);

      backend.routes.clear();
      await tapOn(tester, find.text('Try again'));
      expect(find.text('PWD-****-****-*042'), findsOneWidget);

      // The server answers that the store has no such record.
      routerOf(container).go('/transactions/ALY-26-9999999');
      await settle(tester);
      expect(find.text('Transaction not found'), findsOneWidget);
      expect(
        find.text('Your store has no record with this reference number.'),
        findsOneWidget,
      );
    });

    testWidgets('a photo that did not load: Try again is its own button, not '
        'a zoom', (tester) async {
      // Photos never load in widget tests: every request gets a 400.
      final container = await openHistory(tester);
      routerOf(container).go('/transactions/ALY-26-0000011/receipt');
      await settle(tester);

      expect(
        find.text('The receipt photo could not be loaded.'),
        findsOneWidget,
      );
      expect(find.byType(ZoomablePhoto), findsNothing);
      await tapOn(tester, find.text('Try again'));
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.text('The receipt photo could not be loaded.'),
        findsOneWidget,
      );
    });

    testWidgets('a record with an OR number shows it in the details', (
      tester,
    ) async {
      await openHistory(tester);
      await tapOn(tester, find.text('Discount History'));
      await tapOn(tester, find.textContaining('ALY-26-0000011'));
      expect(find.text('OR number'), findsOneWidget);
      expect(find.text('55501'), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/samples.dart';
import '../helpers/test_app.dart';

void main() {
  group('Home (FR-20)', () {
    testWidgets('counts today by the Manila day, not the phone day', (
      tester,
    ) async {
      final backend = FakeBackend()
        ..transactions = [
          // 00:10 on 23 Dec in Manila (16:10 UTC on 22 Dec): today.
          transactionJson(
            reference: 'ALY-26-0000003',
            createdAt: '2026-12-22T16:10:00.000Z',
            discountCentavos: 5000,
            discountType: 'five',
          ),
          // 23:59 on 22 Dec in Manila: yesterday.
          transactionJson(
            reference: 'ALY-26-0000002',
            createdAt: '2026-12-22T15:59:00.000Z',
            discountCentavos: 9400,
          ),
          // 07:00 on 23 Dec in Manila (23:00 UTC on 22 Dec): today.
          transactionJson(
            reference: 'ALY-26-0000004',
            createdAt: '2026-12-22T23:00:00.000Z',
            discountCentavos: 2500,
            cardType: 'pwd',
            masked: 'PWD-****-****-*042',
            cardholderName: 'SAMPLE Jose Santos',
          ),
        ];
      // 08:00 on 23 Dec in Manila (00:00 UTC).
      await pumpApp(tester, backend: backend, now: DateTime.utc(2026, 12, 23));

      // Two of the three fall on 23 Dec in Manila.
      expect(
        find.bySemanticsLabel(RegExp(r"^Today's transactions: 2\.")),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Total discounts issued: ₱75\.00\.')),
        findsOneWidget,
      );
      // The total can include 5% discounts, so no "20%" beside it.
      expect(find.textContaining('20%'), findsNothing);
      expect(find.text('Verify card'), findsOneWidget);

      await scrollToEnd(tester);
      expect(find.textContaining('ALY-26-0000003'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000004'), findsOneWidget);
      expect(find.textContaining('ALY-26-0000002'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a receipt without amounts is counted, left out of the total '
        'and never shown as ₱0.00', (tester) async {
      final backend = FakeBackend()
        ..transactions = [
          transactionJson(
            reference: 'ALY-26-0000021',
            createdAt: '2026-12-22T03:00:00.000Z',
            discountCentavos: 5000,
          ),
          unconfirmedJson(
            reference: 'ALY-26-0000022',
            createdAt: '2026-12-22T02:00:00.000Z',
          ),
        ];
      await pumpApp(tester, backend: backend);

      expect(
        find.bySemanticsLabel(RegExp(r"^Today's transactions: 2\.")),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Total discounts issued: ₱50\.00\.')),
        findsOneWidget,
      );
      expect(
        find.text('1 receipt for review is not in this total.'),
        findsOneWidget,
      );
      await scrollToEnd(tester);
      expect(find.text('For review'), findsOneWidget);
      expect(find.text('₱0.00'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Verify card opens the Verify tab', (tester) async {
      final container = await pumpApp(tester);
      await tapOn(tester, find.text('Verify card'));
      expect(locationOf(container), '/verify');
      expect(find.text('Scan ID'), findsOneWidget);
    });

    testWidgets('an empty day says so', (tester) async {
      await pumpApp(tester);
      await scrollToEnd(tester);
      expect(find.text('No transactions yet today.'), findsOneWidget);
      expect(find.byType(Scrollable), findsWidgets);
    });

    testWidgets('a list that could not load is not shown as zero; Try again '
        'loads it', (tester) async {
      final backend = FakeBackend()..transactions = sampleHistory();
      backend.routes['GET /transactions'] = offline;
      await pumpApp(tester, backend: backend);

      expect(find.text('0'), findsNothing);
      expect(find.text('₱0.00'), findsNothing);
      expect(find.text('—'), findsNWidgets(2));
      await scrollToEnd(tester);
      expect(find.text('No transactions yet today.'), findsNothing);
      expect(
        find.text("Today's transactions could not be loaded."),
        findsOneWidget,
      );

      backend.routes.clear();
      await tapOn(tester, find.text('Try again'));
      await scrollToTop(tester);
      expect(
        find.bySemanticsLabel(RegExp(r"^Today's transactions: 2\.")),
        findsOneWidget,
      );
    });

    testWidgets('pulling down while offline keeps the message', (tester) async {
      final backend = FakeBackend();
      backend.routes['GET /transactions'] = offline;
      await pumpApp(tester, backend: backend);

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await settle(tester, frames: 20);
      expect(backend.requestsTo('GET', '/transactions'), hasLength(2));
      expect(find.text('—'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no connection later: the saved copy stays, with a note', (
      tester,
    ) async {
      final backend = FakeBackend()..transactions = sampleHistory();
      await pumpApp(tester, backend: backend);

      backend.routes['GET /transactions'] = offline;
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await settle(tester, frames: 20);
      expect(find.text('Offline'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r"^Today's transactions: 2\.")),
        findsOneWidget,
      );
    });

    testWidgets('a save after the list failed to load brings in the whole '
        'day, not that record alone', (tester) async {
      final backend = FakeBackend()..transactions = sampleHistory();
      backend.routes['GET /transactions'] = offline;
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
      );

      backend.routes.clear();
      await verifyTyped(tester, container, validScId);
      await tapOn(tester, find.text('Continue to transaction'));
      await tapOn(tester, find.text('Take photo'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Save Transaction'));
      expect(locationOf(container), '/verify/saved');

      routerOf(container).go('/home');
      await settle(tester);
      // The two of today that were on the server, and the new one.
      expect(
        find.bySemanticsLabel(RegExp(r"^Today's transactions: 3\.")),
        findsOneWidget,
      );
    });
  });
}

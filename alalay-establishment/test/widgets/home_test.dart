import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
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
  });
}

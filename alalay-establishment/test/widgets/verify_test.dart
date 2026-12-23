import 'package:capstone_alalay/core/utils/text_width.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

void main() {
  group('Verify (FR-21, FR-22)', () {
    testWidgets('two tabs, "QR code" only, and the typed ID stays visible', (
      tester,
    ) async {
      final backend = FakeBackend();
      final container = await pumpApp(tester, backend: backend);
      await openVerify(tester, container);

      expect(find.text('Scan ID'), findsOneWidget);
      expect(find.text('Enter ID number'), findsOneWidget);
      // Side by side as in the design, even on a 360 dp phone.
      expect(
        tester.getCenter(find.text('Scan ID')).dy,
        tester.getCenter(find.text('Enter ID number')).dy,
      );
      expect(allText(tester).toLowerCase(), isNot(contains('barcode')));

      await tapOn(tester, find.text('Enter ID number'));
      expect(allText(tester).toLowerCase(), isNot(contains('barcode')));
      // No separate card type sheet: the prefix gives the type.
      expect(find.textContaining('Senior Citizen ID number'), findsNothing);

      await tester.enterText(find.byType(TextFormField), 'sc-test-0187-2041');
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, validScId);
      expect(field.obscureText, isFalse);

      await tapOn(tester, find.text('Verify ID'));
      expect(
        backend.requestsTo('GET', '/cards/verify/$validScId'),
        hasLength(1),
      );
      expect(locationOf(container), '/verify/result');
      expect(find.text('Valid card'), findsOneWidget);
      expect(find.text('Continue to transaction'), findsOneWidget);
      // Masked on the result, even though it was typed in full.
      expect(find.text('SC-****-****-*041'), findsOneWidget);
      expect(allText(tester), isNot(contains(validScId)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a malformed ID is not sent', (tester) async {
      final backend = FakeBackend();
      final container = await pumpApp(tester, backend: backend);
      await verifyTyped(tester, container, 'SC-12');
      expect(
        find.text(
          breakAfterHyphens(
            'Use the format SC-XXXX-0000-0000 or PWD-XXXX-0000-0000.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        backend.requests.where((r) => r.path.startsWith('/cards')),
        isEmpty,
      );
    });

    for (final (id, masked, reason) in [
      (
        unknownId,
        'SC-****-****-*013',
        'This ID number is not registered in ALALAY.',
      ),
      (inactiveId, 'SC-****-****-*012', 'This card is inactive.'),
      (revokedId, 'SC-****-****-*014', 'This card was revoked.'),
      (expiredId, 'SC-****-****-*011', 'This card expired on 31 Jan 2026.'),
    ]) {
      testWidgets('one "Not valid" screen: $reason', (tester) async {
        final container = await pumpApp(tester);
        await verifyTyped(tester, container, id);

        expect(locationOf(container), '/verify/result');
        expect(find.text('Not valid'), findsOneWidget);
        expect(find.text(reason), findsOneWidget);
        // Said in words and with an icon, not by color alone.
        expect(find.byIcon(Icons.close), findsOneWidget);
        expect(find.text('Number checked'), findsOneWidget);
        expect(find.text(masked), findsOneWidget);
        expect(allText(tester), isNot(contains(id)));
        expect(find.text('Cardholder'), findsNothing);
        // No way to continue to the receipt.
        expect(find.textContaining('Continue'), findsNothing);
        routerOf(container).go('/verify/receipt');
        await settle(tester);
        expect(locationOf(container), '/verify');

        // The page is still open on the tab used last.
        expect(find.byType(TextFormField), findsOneWidget);
      });
    }

    testWidgets('"Verify another card" goes back to the tab used last', (
      tester,
    ) async {
      final scanner = FakeScanner();
      final container = await pumpApp(tester, scanner: scanner);
      await openVerify(tester, container);
      scanner.emit(inactiveId);
      await settle(tester);
      expect(find.text('Not valid'), findsOneWidget);
      await tapOn(tester, find.text('Verify another card'));
      expect(locationOf(container), '/verify');
      expect(find.byType(TextFormField), findsNothing);

      await verifyTyped(tester, container, unknownId);
      await tapOn(tester, find.text('Verify another card'));
      expect(locationOf(container), '/verify');
      expect(find.byType(TextFormField), findsOneWidget);
      // The number of the last card is not kept.
      expect(fieldText(tester, 0), isEmpty);
    });

    testWidgets('a valid card shows only what confirms it: no barangay, no '
        'weekly use', (tester) async {
      final container = await pumpApp(tester);
      await verifyTyped(tester, container, validScId);
      final text = allText(tester);
      expect(text, contains('SAMPLE Rosa Dela Cruz'));
      expect(text, contains('Senior Citizen'));
      expect(text, contains('31 Dec 2030'));
      expect(text, isNot(contains('Sample Barangay')));
      expect(text.toLowerCase(), isNot(contains('barangay')));
      expect(text, isNot(contains('125.00')));
    });

    testWidgets('scanner: an unreadable QR, then the QR on a printed card', (
      tester,
    ) async {
      final backend = FakeBackend();
      final scanner = FakeScanner();
      final container = await pumpApp(
        tester,
        backend: backend,
        scanner: scanner,
      );
      await openVerify(tester, container);

      scanner.emit('not an ALALAY code');
      await settle(tester);
      expect(find.text('QR code not readable'), findsOneWidget);
      expect(find.text('Continue to transaction'), findsNothing);
      // Nothing from an unreadable code is sent or kept.
      expect(
        backend.requests.where((r) => r.path.startsWith('/cards')),
        isEmpty,
      );

      await tapOn(tester, find.text('Scan again'));
      expect(locationOf(container), '/verify');

      // The QR code on the card holds the ID number as plain text.
      scanner.emit(validPwdId);
      await settle(tester);
      expect(
        backend.requestsTo('GET', '/cards/verify/$validPwdId'),
        hasLength(1),
      );
      expect(find.text('Valid card'), findsOneWidget);
      expect(find.text('PWD-****-****-*042'), findsOneWidget);
      expect(find.text('PWD'), findsOneWidget);
    });

    testWidgets('no connection: try again checks the same card', (
      tester,
    ) async {
      final backend = FakeBackend();
      var calls = 0;
      backend.routes['GET /cards/verify/$validScId'] = (o) {
        calls++;
        if (calls == 1) offline(o);
        return null;
      };
      final container = await pumpApp(tester, backend: backend);
      await verifyTyped(tester, container, validScId);

      expect(find.text('Could not check the card'), findsOneWidget);
      expect(find.text('Continue to transaction'), findsNothing);
      await tapOn(tester, find.text('Try again'));
      expect(calls, 2);
      expect(find.text('Valid card'), findsOneWidget);
    });
  });
}

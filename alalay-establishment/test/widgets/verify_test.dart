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

    testWidgets('expired: "Expired on", "Verify another card", no continue', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await verifyTyped(tester, container, expiredId);

      expect(find.text('Expired card'), findsOneWidget);
      expect(find.text('Expired on'), findsOneWidget);
      expect(find.text('31 Jan 2026'), findsOneWidget);
      expect(find.text('SC-****-****-*011'), findsOneWidget);
      expect(allText(tester), isNot(contains(expiredId)));
      expect(find.text('Continue to transaction'), findsNothing);
      expect(find.textContaining('Failed'), findsNothing);
      // The API returned no cardholder details, so none are shown.
      expect(find.text('Cardholder'), findsNothing);

      await tapOn(tester, find.text('Verify another card'));
      expect(locationOf(container), '/verify');
      expect(find.text('Scan ID'), findsOneWidget);
    });

    testWidgets('inactive and not found look the same and cannot continue', (
      tester,
    ) async {
      final container = await pumpApp(tester);

      await verifyTyped(tester, container, inactiveId);
      expect(find.text('Inactive card'), findsOneWidget);
      expect(find.text('SC-****-****-*012'), findsOneWidget);
      expect(find.text('Continue to transaction'), findsNothing);
      expect(find.text('Verify another card'), findsOneWidget);
      // Status is said in words and an icon, not by color alone.
      expect(find.byIcon(Icons.remove), findsOneWidget);

      await tapOn(tester, find.text('Verify another card'));
      await verifyTyped(tester, container, unknownId);
      expect(find.text('Card not found'), findsOneWidget);
      expect(find.text('Continue to transaction'), findsNothing);
      expect(find.text('Scan again'), findsOneWidget);
      expect(find.text('Enter ID'), findsOneWidget);
      expect(allText(tester), isNot(contains(unknownId)));
    });

    testWidgets('scanner: an unreadable QR, then the QR from the app', (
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

      // The Beneficiary App's QR holds the ID number as plain text.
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

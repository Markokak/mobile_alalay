import 'package:capstone_alalay/features/receipt/data/receipt_camera.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/samples.dart';
import '../helpers/test_app.dart';

const photo1 = '/test-photos/receipt-1.jpg';
const photo2 = '/test-photos/receipt-2.jpg';

/// Checks a valid card and continues to the receipt photo.
Future<void> continueWithValidCard(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await verifyTyped(tester, container, validScId);
  await tapOn(tester, find.text('Continue to transaction'));
}

/// Valid card → photo → Read receipt.
Future<void> photoAndRead(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await continueWithValidCard(tester, container);
  await tapOn(tester, find.text('Take photo'));
  await tapOn(tester, find.text('Read receipt'));
}

Map<String, dynamic> onlyPost(FakeBackend backend) =>
    FakeBackend.bodyOf(backend.requestsTo('POST', '/transactions').single);

void main() {
  group('Recording a discount (FR-23, FR-24)', () {
    testWidgets(
      'new order: photo, read, check, then save; nothing saved before',
      (tester) async {
        final backend = FakeBackend();
        final camera = FakeCamera();
        final ocr = FakeOcr([pharmacyReceipt]);
        final container = await pumpApp(
          tester,
          backend: backend,
          camera: camera,
          ocr: ocr,
        );
        await continueWithValidCard(tester, container);

        // 1. Photo of the receipt, camera only.
        expect(locationOf(container), '/verify/receipt');
        expect(find.text('Take photo'), findsOneWidget);
        expect(allText(tester).toLowerCase(), isNot(contains('gallery')));
        await tapOn(tester, find.text('Take photo'));
        expect(camera.taken, 1);

        // 2. Preview with Retake; the main button reads the receipt.
        expect(locationOf(container), '/verify/receipt/preview');
        expect(find.text('Retake'), findsOneWidget);
        await tapOn(tester, find.text('Read receipt'));
        expect(ocr.readPaths, [photo1]);

        // 3. Check before saving: the values come from the receipt and
        // nothing is saved yet.
        expect(locationOf(container), '/verify/receipt/check');
        expect(find.text('Check before saving'), findsWidgets);
        expect(backend.requestsTo('POST', '/transactions'), isEmpty);
        expect(fieldText(tester, 0), '470.00');
        expect(fieldText(tester, 1), '83.93');
        expect(
          find.text('The photo is saved with this record.'),
          findsOneWidget,
        );
        expect(find.text('SC-****-****-*041'), findsOneWidget);
        expect(allText(tester), isNot(contains(validScId)));
        // A label word is never split, even beside a long store name:
        // "Establishment" keeps one line (16 sp text, line height 1.45).
        expect(
          tester
              .getSize(find.text('Establishment', skipOffstage: false))
              .height,
          lessThan(16 * 2),
        );

        await tapOn(tester, find.text('Save Transaction'));

        final body = onlyPost(backend);
        expect(body['idNumber'], validScId);
        expect(body['cashierName'], cashierAna['name']);
        expect(body['totalCentavos'], 47000);
        expect(body['discountCentavos'], 8393);
        expect(body['discountType'], 'twenty');
        expect(body['itemCategories'], ['medicine']);
        expect(body['receiptStatus'], 'ok');
        expect(body['cashierCorrected'], isFalse);
        expect(body['clientRequestId'], isA<String>());
        expect((body['clientRequestId'] as String).length, greaterThan(10));

        // 4. Saved.
        expect(locationOf(container), '/verify/saved');
        expect(find.text('Saved'), findsWidgets);
        expect(find.text('Reference ALY-26-0000100'), findsOneWidget);
        expect(find.text('Needs review'), findsNothing);
        expect(find.text('Verify another card'), findsOneWidget);
        expect(find.text('View details'), findsOneWidget);
        for (final gone in ['Skip for now', 'Attach receipt', 'Link receipt']) {
          expect(find.textContaining(gone), findsNothing);
        }
        expect(tester.takeException(), isNull);

        await tapOn(tester, find.text('View details'));
        expect(locationOf(container), '/transactions/ALY-26-0000100');
      },
    );

    testWidgets('a changed value is marked and sent as corrected', (
      tester,
    ) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);

      expect(find.text('Changed by cashier'), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(0), '480.00');
      await tester.pump();
      expect(find.text('Changed by cashier'), findsOneWidget);

      // The discount type is the cashier's to correct too.
      await tapOn(tester, find.text('5% BNPC'));
      await tapOn(tester, find.text('Save Transaction'));

      final body = onlyPost(backend);
      expect(body['totalCentavos'], 48000);
      expect(body['discountType'], 'five');
      expect(body['cashierCorrected'], isTrue);
      expect(locationOf(container), '/verify/saved');
    });

    testWidgets('unclear once: one retake is asked, then the new photo is '
        'read', (tester) async {
      final backend = FakeBackend();
      final camera = FakeCamera();
      final ocr = FakeOcr([unclear(UnclearReason.tooDark), pharmacyReceipt]);
      final container = await pumpApp(
        tester,
        backend: backend,
        camera: camera,
        ocr: ocr,
      );
      await photoAndRead(tester, container);

      expect(locationOf(container), '/verify/receipt/preview');
      expect(find.text('The photo is not clear'), findsOneWidget);
      expect(find.textContaining('It is too dark.'), findsOneWidget);
      expect(find.textContaining('Take one more photo.'), findsOneWidget);
      expect(find.text('Type the values'), findsNothing);
      expect(find.text('Read receipt'), findsNothing);

      await tapOn(tester, find.text('Retake photo'));
      expect(camera.taken, 2);
      expect(find.text('The photo is not clear'), findsNothing);

      await tapOn(tester, find.text('Read receipt'));
      expect(ocr.readPaths, [photo1, photo2]);
      expect(locationOf(container), '/verify/receipt/check');
      expect(fieldText(tester, 0), '470.00');

      await tapOn(tester, find.text('Save Transaction'));
      expect(onlyPost(backend)['receiptStatus'], 'ok');
    });

    testWidgets('unclear twice: the cashier types the values; saved for '
        'review with the photo', (tester) async {
      final backend = FakeBackend();
      final ocr = FakeOcr([
        unclear(UnclearReason.tooDark),
        unclear(UnclearReason.valuesMissing),
      ]);
      final container = await pumpApp(tester, backend: backend, ocr: ocr);
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Retake photo'));
      await tapOn(tester, find.text('Read receipt'));

      expect(find.text('The photo is still not clear'), findsOneWidget);
      expect(
        find.textContaining('The record will be saved for review'),
        findsOneWidget,
      );
      expect(find.text('Type the values'), findsOneWidget);
      expect(find.text('Retake photo'), findsOneWidget);

      await tapOn(tester, find.text('Type the values'));
      expect(locationOf(container), '/verify/receipt/check');
      expect(find.text('Values typed by the cashier'), findsOneWidget);
      expect(fieldText(tester, 0), isEmpty);
      expect(fieldText(tester, 1), isEmpty);
      expect(find.text('The photo is saved with this record.'), findsOneWidget);
      // Categories are suggested from the store type.
      expect(
        find.text('Suggested from the store type. Change it if needed.'),
        findsOneWidget,
      );

      // Total, discount and discount type stay required.
      await tapOn(tester, find.text('Save Transaction'));
      expect(find.text('Enter the purchase amount.'), findsOneWidget);
      expect(find.text('Enter the discount.'), findsOneWidget);
      expect(find.text('Choose the discount type.'), findsOneWidget);
      expect(backend.requestsTo('POST', '/transactions'), isEmpty);

      await tester.enterText(find.byType(TextFormField).at(0), '470.00');
      await tester.enterText(find.byType(TextFormField).at(1), '83.93');
      await tester.pump();
      await tapOn(tester, find.text('20%'));
      await tapOn(tester, find.text('Save Transaction'));

      final body = onlyPost(backend);
      expect(body['totalCentavos'], 47000);
      expect(body['discountCentavos'], 8393);
      expect(body['discountType'], 'twenty');
      expect(body['itemCategories'], ['medicine']);
      expect(body['receiptStatus'], 'needsReview');
      expect(body['cashierCorrected'], isTrue);

      expect(locationOf(container), '/verify/saved');
      expect(find.text('Needs review'), findsWidgets);
      expect(
        find.text(
          'The review team will check this record. '
          'The discount is recorded.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a mixed 5% and 20% receipt is saved for review', (
      tester,
    ) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([mixedReceipt]),
      );
      await photoAndRead(tester, container);

      expect(find.text('Will be saved for review'), findsOneWidget);
      expect(find.textContaining('both 5% and 20% discounts'), findsOneWidget);
      await tapOn(tester, find.text('Save Transaction'));

      final body = onlyPost(backend);
      expect(body['discountType'], 'mixed');
      expect(body['receiptStatus'], 'needsReview');
      expect(body['itemCategories'], ['medicine', 'bnpc']);
      expect(find.text('Needs review'), findsWidgets);
    });

    testWidgets('flags are information and never block saving', (tester) async {
      final backend = FakeBackend()
        ..saveFlags = ['overBnpcWeeklyCap', 'unusualFrequency'];
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Save Transaction'));

      expect(locationOf(container), '/verify/saved');
      expect(find.text('Saved'), findsWidgets);
      expect(find.text('Over the weekly BNPC limit'), findsOneWidget);
      expect(find.text('Card used more often than usual'), findsOneWidget);
      expect(find.text('Verify another card'), findsOneWidget);
    });

    testWidgets('a lost answer: Save again sends the same clientRequestId '
        'and the receipt is recorded once', (tester) async {
      final backend = FakeBackend();
      var posts = 0;
      backend.routes['POST /transactions'] = (o) {
        posts++;
        final answer = backend.saveTransaction(FakeBackend.bodyOf(o));
        // The server saved it, but the answer never reached the phone.
        if (posts == 1) offline(o);
        return answer;
      };
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);

      await tapOn(tester, find.text('Save Transaction'));
      expect(find.text('Not saved'), findsOneWidget);
      expect(
        find.textContaining('The receipt will not be saved twice.'),
        findsOneWidget,
      );
      expect(locationOf(container), '/verify/receipt/check');

      await tapOn(tester, find.text('Save Transaction'));
      final requests = backend.requestsTo('POST', '/transactions');
      expect(requests, hasLength(2));
      final ids = {
        for (final r in requests) FakeBackend.bodyOf(r)['clientRequestId'],
      };
      expect(ids, hasLength(1));
      expect(backend.transactions, hasLength(1));
      expect(locationOf(container), '/verify/saved');
      expect(find.text('Reference ALY-26-0000100'), findsOneWidget);
    });

    testWidgets('a save that fails: seen at once, the values stay, and Save '
        'works again', (tester) async {
      final backend = FakeBackend();
      backend.routes['POST /transactions'] = offline;
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);
      await tester.enterText(find.byType(TextFormField).at(0), '480.00');
      await tester.enterText(find.byType(TextFormField).at(1), '96.00');
      await tester.pump();
      await tapOn(tester, find.text('Food'));

      // Twice, as a cashier with a weak connection would.
      for (var attempt = 1; attempt <= 2; attempt++) {
        await tapOn(tester, find.text('Save Transaction'));
        expect(backend.requestsTo('POST', '/transactions'), hasLength(attempt));
        expectInView(tester, find.text('Not saved'));
        expectInView(tester, find.textContaining('The connection was lost.'));
        expectInView(tester, find.text('Save Transaction'));
        expect(fieldText(tester, 0), '480.00');
        expect(fieldText(tester, 1), '96.00');
      }

      backend.routes.clear();
      // The button is right there: no scrolling needed.
      await tester.tap(find.text('Save Transaction'));
      await settle(tester);

      final bodies = [
        for (final r in backend.requestsTo('POST', '/transactions'))
          FakeBackend.bodyOf(r),
      ];
      expect(bodies, hasLength(3));
      for (final body in bodies) {
        expect(body['totalCentavos'], 48000);
        expect(body['discountCentavos'], 9600);
        expect(body['itemCategories'], ['medicine', 'food']);
        expect(body['clientRequestId'], bodies.first['clientRequestId']);
      }
      expect(backend.transactions, hasLength(1));
      expect(locationOf(container), '/verify/saved');
    });

    testWidgets('a value that stops Save is brought into view', (tester) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([
          unclear(UnclearReason.tooDark),
          unclear(UnclearReason.valuesMissing),
        ]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Retake photo'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Type the values'));

      Future<void> type(int field, String amount) async {
        await tester.enterText(find.byType(TextFormField).at(field), amount);
        // As with the keyboard open: it covers the lower part of the page.
        tester.view.viewInsets = const FakeViewPadding(bottom: 280 * 3);
        await settle(tester);
      }

      await tapOn(tester, find.text('Save Transaction'));
      expectInView(tester, find.text('Enter the purchase amount.'));

      await type(0, '470.00');
      await tapOn(tester, find.text('Save Transaction'));
      expectInView(tester, find.text('Enter the discount.'));

      await type(1, '500.00');
      await tapOn(tester, find.text('Save Transaction'));
      expectInView(
        tester,
        find.text('The discount cannot be more than the purchase amount.'),
      );

      await type(1, '83.93');
      await tapOn(tester, find.text('Save Transaction'));
      expectInView(tester, find.text('Choose the discount type.'));
      expect(backend.requestsTo('POST', '/transactions'), isEmpty);

      await tapOn(tester, find.text('20%'));
      await tapOn(tester, find.text('Save Transaction'));
      expect(locationOf(container), '/verify/saved');
    });

    testWidgets('Retake photo when the camera fails: seen at once, the values '
        'stay', (tester) async {
      final camera = FakeCamera();
      final container = await pumpApp(
        tester,
        camera: camera,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);
      await tester.enterText(find.byType(TextFormField).at(0), '480.00');
      await tester.pump();

      camera.failNext = ReceiptCameraFailure.unavailable;
      await tapOn(tester, find.text('Retake photo'));
      expect(locationOf(container), '/verify/receipt/check');
      expectInView(tester, find.text('Camera not available'));
      expect(fieldText(tester, 0), '480.00');
    });

    for (final textScale in [1.0, 2.0]) {
      testWidgets('camera access turned off: says how to allow it, in view '
          '(text x$textScale)', (tester) async {
        final camera = FakeCamera()
          ..failNext = ReceiptCameraFailure.accessDenied;
        final container = await pumpApp(
          tester,
          camera: camera,
          textScale: textScale,
        );
        await continueWithValidCard(tester, container);
        await tapOn(tester, find.text('Take photo'));

        expectInView(tester, find.text('Camera not available'));
        expectInView(
          tester,
          find.textContaining('Allow camera access'),
          long: true,
        );
        expect(locationOf(container), '/verify/receipt');
        expect(camera.taken, 0);
      });
    }
  });

  group('A save without an answer, then the same card is checked again', () {
    const offerTitle = 'A save was not confirmed';

    Set<Object?> sentIds(FakeBackend backend) => {
      for (final r in backend.requestsTo('POST', '/transactions'))
        FakeBackend.bodyOf(r)['clientRequestId'],
    };

    /// Saves a receipt that gets no answer. [recorded]: the server saved it
    /// and only the answer was lost. The next save works again.
    Future<(FakeBackend, ProviderContainer)> saveWithoutAnswer(
      WidgetTester tester, {
      bool recorded = true,
      List<ReceiptOcrOutcome> nextReceipts = const [],
    }) async {
      final backend = FakeBackend();
      backend.routes['POST /transactions'] = (o) {
        if (recorded) backend.saveTransaction(FakeBackend.bodyOf(o));
        offline(o);
      };
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt, ...nextReceipts]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Save Transaction'));
      expect(find.text('Not saved'), findsOneWidget);
      backend.routes.clear();
      return (backend, container);
    }

    for (final recorded in [true, false]) {
      testWidgets('finishing it gives one record '
          '(${recorded ? 'the server had it' : 'the server never got it'})', (
        tester,
      ) async {
        final (backend, container) = await saveWithoutAnswer(
          tester,
          recorded: recorded,
        );
        expect(backend.transactions, hasLength(recorded ? 1 : 0));

        await verifyTyped(tester, container, validScId);
        expect(find.text(offerTitle), findsOneWidget);
        expect(find.text('Continue to transaction'), findsNothing);
        expect(find.text('₱470.00'), findsOneWidget);
        expect(find.text('₱83.93'), findsOneWidget);
        expect(allText(tester), isNot(contains(validScId)));

        await tapOn(tester, find.text('Finish saving'));
        expect(locationOf(container), '/verify/saved');
        expect(find.text('Reference ALY-26-0000100'), findsOneWidget);
        expect(backend.transactions, hasLength(1));
        expect(backend.requestsTo('POST', '/transactions'), hasLength(2));
        expect(sentIds(backend), hasLength(1));

        // Settled: the next check of this card starts a new receipt.
        await verifyTyped(tester, container, validScId);
        expect(find.text(offerTitle), findsNothing);
        expect(find.text('Continue to transaction'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('it is still offered after the app was closed, and the ID '
        'number was never stored', (tester) async {
      final (backend, _) = await saveWithoutAnswer(tester);
      final stored = await storedOnPhone();
      expect(stored, contains(sentIds(backend).single));
      expect(stored, isNot(contains(validScId)));

      final container = await pumpApp(tester, backend: backend, reopened: true);
      await verifyTyped(tester, container, validScId);
      expect(find.text(offerTitle), findsOneWidget);
      await tapOn(tester, find.text('Finish saving'));

      expect(locationOf(container), '/verify/saved');
      expect(backend.transactions, hasLength(1));
      expect(sentIds(backend), hasLength(1));
    });

    testWidgets('going back to the result of the same check offers it too', (
      tester,
    ) async {
      final (_, container) = await saveWithoutAnswer(tester);
      for (var i = 0; i < 3; i++) {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }
      expect(locationOf(container), '/verify/result');
      expect(find.text(offerTitle), findsOneWidget);
      expect(find.text('Continue to transaction'), findsNothing);
    });

    testWidgets('still no connection: says so and keeps the save', (
      tester,
    ) async {
      final (backend, container) = await saveWithoutAnswer(tester);
      await verifyTyped(tester, container, validScId);
      backend.routes['POST /transactions'] = offline;
      await tapOn(tester, find.text('Finish saving'));

      expect(locationOf(container), '/verify/result');
      expect(
        find.textContaining('The connection was lost again.'),
        findsOneWidget,
      );
      backend.routes.clear();
      await tapOn(tester, find.text('Finish saving'));
      expect(locationOf(container), '/verify/saved');
      expect(backend.transactions, hasLength(1));
      expect(sentIds(backend), hasLength(1));
    });

    testWidgets('another card is not affected', (tester) async {
      final (_, container) = await saveWithoutAnswer(tester);
      await verifyTyped(tester, container, validPwdId);
      expect(find.text(offerTitle), findsNothing);
      expect(find.text('Continue to transaction'), findsOneWidget);
    });

    testWidgets('removing it asks first; the next receipt gets its own id', (
      tester,
    ) async {
      final (backend, container) = await saveWithoutAnswer(
        tester,
        recorded: false,
        nextReceipts: [pharmacyReceipt],
      );
      await verifyTyped(tester, container, validScId);

      await tapOn(tester, find.text('Remove this save'));
      expect(find.textContaining('the sale was cancelled'), findsOneWidget);
      await tapOn(tester, find.text('Cancel'));
      expect(find.text(offerTitle), findsOneWidget);

      await tapOn(tester, find.text('Remove this save'));
      await tapOn(tester, find.text('Remove'));
      expect(find.text(offerTitle), findsNothing);

      await tapOn(tester, find.text('Continue to transaction'));
      await tapOn(tester, find.text('Take photo'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Save Transaction'));
      expect(locationOf(container), '/verify/saved');
      expect(backend.transactions, hasLength(1));
      expect(sentIds(backend), hasLength(2));
    });
  });
}

import 'package:capstone_alalay/core/widgets/card_type_badge.dart';
import 'package:capstone_alalay/core/widgets/key_value_row.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_camera.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:dio/dio.dart';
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

RequestOptions onlyPost(FakeBackend backend) =>
    backend.requestsTo('POST', '/transactions').single;

/// What the only `POST /transactions` sent.
Map<String, dynamic> onlyBody(FakeBackend backend) =>
    FakeBackend.bodyOf(onlyPost(backend));

/// The value beside [label] on the check, saved and details pages.
String valueOf(WidgetTester tester, String label) {
  final row = tester
      .widgetList<KeyValueRow>(find.byType(KeyValueRow))
      .singleWhere((r) => r.label == label);
  final badge = row.valueWidget;
  return row.value ?? (badge is DiscountTypeBadge ? badge.type.name : '$badge');
}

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
        expect(valueOf(tester, 'Purchase amount'), '₱470.00');
        expect(valueOf(tester, 'Discount'), '− ₱83.93');
        expect(valueOf(tester, 'Discount type'), 'twenty');
        expect(valueOf(tester, 'Item categories'), 'Medicine');
        // Nothing can be typed or picked: a wrong value means a rescan.
        expect(find.byType(EditableText), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.text('Rescan receipt'), findsOneWidget);
        expect(find.textContaining('Still wrong?'), findsNothing);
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

        final body = onlyBody(backend);
        expect(body['idNumber'], validScId);
        expect(body['cashierName'], cashierAna);
        expect(body['totalCentavos'], 47000);
        expect(body['discountCentavos'], 8393);
        expect(body['discountType'], 'twenty');
        expect(body['itemCategories'], ['medicine']);
        expect(body['reviewReasons'], isEmpty);
        expect(body['clientRequestId'], isA<String>());
        expect((body['clientRequestId'] as String).length, greaterThan(10));
        // The photo goes in the same request.
        expect(FakeBackend.photosOf(onlyPost(backend)), hasLength(1));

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

    testWidgets('a wrong value: the receipt is rescanned and read again', (
      tester,
    ) async {
      final backend = FakeBackend();
      final camera = FakeCamera();
      final ocr = FakeOcr([misreadReceipt, pharmacyReceipt]);
      final container = await pumpApp(
        tester,
        backend: backend,
        camera: camera,
        ocr: ocr,
      );
      await photoAndRead(tester, container);
      expect(valueOf(tester, 'Purchase amount'), '₱970.00');

      await tapOn(tester, find.text('Rescan receipt'));
      expect(camera.taken, 2);
      expect(locationOf(container), '/verify/receipt/preview');
      await tapOn(tester, find.text('Read receipt'));
      expect(ocr.readPaths, [photo1, photo2]);
      expect(valueOf(tester, 'Purchase amount'), '₱470.00');

      await tapOn(tester, find.text('Save Transaction'));
      final body = onlyBody(backend);
      expect(body['totalCentavos'], 47000);
      expect(body['reviewReasons'], isEmpty);
      expect(find.text('Needs review'), findsNothing);
    });

    testWidgets('still wrong after a rescan: asks, then saved for review '
        'without showing the amounts', (tester) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([misreadReceipt, misreadReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Rescan receipt'));
      await tapOn(tester, find.text('Read receipt'));

      await tapOn(tester, find.text('Still wrong? Save for review'));
      expect(find.text('Save for review?'), findsOneWidget);
      await tapOn(tester, find.text('Cancel'));
      expect(backend.requestsTo('POST', '/transactions'), isEmpty);
      expect(find.text('Save Transaction'), findsOneWidget);

      await tapOn(tester, find.text('Still wrong? Save for review'));
      await tapOn(tester, find.text('Save for review'));

      final body = onlyBody(backend);
      expect(body['reviewReasons'], ['wrongValues']);
      // What the phone read goes to the review team, with the photo.
      expect(body['totalCentavos'], 97000);
      expect(FakeBackend.photosOf(onlyPost(backend)), hasLength(1));

      expect(locationOf(container), '/verify/saved');
      expect(find.text('Needs review'), findsWidgets);
      expect(
        find.textContaining(
          'The cashier reported that the values were read '
          'wrong.',
        ),
        findsOneWidget,
      );
      expect(valueOf(tester, 'Purchase amount'), 'For review');
      expect(valueOf(tester, 'Discount'), 'For review');
      expect(allText(tester), isNot(contains('970.00')));
    });

    testWidgets('a report of wrong values is repeated when the save has to '
        'be sent again', (tester) async {
      final backend = FakeBackend();
      backend.routes['POST /transactions'] = offline;
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([misreadReceipt, misreadReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Rescan receipt'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Still wrong? Save for review'));
      await tapOn(tester, find.text('Save for review'));
      expect(find.text('Not saved'), findsOneWidget);
      expect(find.text('Save Transaction'), findsNothing);

      backend.routes.clear();
      await tapOn(tester, find.text('Save for review'));
      final bodies = [
        for (final r in backend.requestsTo('POST', '/transactions'))
          FakeBackend.bodyOf(r),
      ];
      expect(bodies, hasLength(2));
      expect(bodies.last, bodies.first);
      expect(bodies.last['reviewReasons'], ['wrongValues']);
      expect(backend.transactions, hasLength(1));
      expect(locationOf(container), '/verify/saved');
    });

    testWidgets('unclear once: a rescan is asked, then the new photo is '
        'read', (tester) async {
      final backend = FakeBackend();
      final camera = FakeCamera();
      final ocr = FakeOcr([darkReceipt, pharmacyReceipt]);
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
      // Not yet: one rescan first.
      expect(find.text('Continue with this photo'), findsNothing);
      expect(find.text('Read receipt'), findsNothing);

      await tapOn(tester, find.text('Rescan receipt'));
      expect(camera.taken, 2);
      expect(find.text('The photo is not clear'), findsNothing);

      await tapOn(tester, find.text('Read receipt'));
      expect(ocr.readPaths, [photo1, photo2]);
      expect(locationOf(container), '/verify/receipt/check');
      expect(valueOf(tester, 'Purchase amount'), '₱470.00');

      await tapOn(tester, find.text('Save Transaction'));
      expect(onlyBody(backend)['reviewReasons'], isEmpty);
    });

    testWidgets('still unclear after a rescan: saved for review with the '
        'photo; what was not read stays empty', (tester) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([darkReceipt, totalOnlyReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Rescan receipt'));
      await tapOn(tester, find.text('Read receipt'));

      expect(find.text('The photo is still not clear'), findsOneWidget);
      expect(find.text('Rescan receipt'), findsOneWidget);
      await tapOn(tester, find.text('Continue with this photo'));

      expect(locationOf(container), '/verify/receipt/check');
      expect(find.text('Will be saved for review'), findsOneWidget);
      expect(valueOf(tester, 'Purchase amount'), '₱470.00');
      for (final label in ['Discount', 'Discount type', 'Item categories']) {
        expect(valueOf(tester, label), 'Not read');
      }
      // Nothing to type, and no category from the store type.
      expect(find.byType(EditableText), findsNothing);
      expect(allText(tester), isNot(contains('Medicine')));
      expect(find.textContaining('Still wrong?'), findsNothing);

      await tapOn(tester, find.text('Save for review'));

      final body = onlyBody(backend);
      expect(body['totalCentavos'], 47000);
      expect(body, containsPair('discountCentavos', isNull));
      expect(body, containsPair('discountType', isNull));
      expect(body['itemCategories'], isEmpty);
      expect(body['reviewReasons'], ['unclear']);
      expect(FakeBackend.photosOf(onlyPost(backend)), hasLength(1));

      expect(locationOf(container), '/verify/saved');
      expect(find.text('Needs review'), findsWidgets);
      expect(
        find.text(
          'The photo is not clear. '
          'The review team will check this record against the photo.',
        ),
        findsOneWidget,
      );
      expect(valueOf(tester, 'Purchase amount'), 'For review');
      expect(valueOf(tester, 'Discount'), 'For review');
      expect(allText(tester), isNot(contains('₱0.00')));
    });

    testWidgets('a receipt with both 5% and 20% is saved for review', (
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
      expect(find.text('Save Transaction'), findsNothing);
      await tapOn(tester, find.text('Save for review'));

      final body = onlyBody(backend);
      expect(body['discountType'], 'mixed');
      expect(body['itemCategories'], ['medicine', 'bnpc']);
      expect(find.text('Needs review'), findsWidgets);
      // The cashier confirmed these values, so they are shown.
      expect(valueOf(tester, 'Purchase amount'), '₱2,000.00');
      expect(valueOf(tester, 'Discount'), '− ₱300.00');
    });

    testWidgets('a lost answer: Save again sends the same clientRequestId '
        'and the receipt is recorded once', (tester) async {
      final backend = FakeBackend();
      var posts = 0;
      backend.routes['POST /transactions'] = (o) {
        posts++;
        final answer = backend.saveTransaction(o);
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

      // Twice, as a cashier with a weak connection would.
      for (var attempt = 1; attempt <= 2; attempt++) {
        await tapOn(tester, find.text('Save Transaction'));
        expect(backend.requestsTo('POST', '/transactions'), hasLength(attempt));
        expectInView(tester, find.text('Not saved'));
        expectInView(tester, find.textContaining('The connection was lost.'));
        expectInView(tester, find.text('Save Transaction'));
        expect(valueOf(tester, 'Purchase amount'), '₱470.00');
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
        expect(body, bodies.first);
      }
      expect(backend.transactions, hasLength(1));
      expect(locationOf(container), '/verify/saved');
    });

    testWidgets('a photo the server does not accept: rescan, then save', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['POST /transactions'] = (_) =>
          jsonBody(415, errorJson('UNSUPPORTED_IMAGE'));
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt, pharmacyReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Save Transaction'));
      expectInView(
        tester,
        find.textContaining('The receipt photo could not be sent.'),
      );

      backend.routes.clear();
      await tapOn(tester, find.text('Rescan receipt'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Save Transaction'));
      expect(locationOf(container), '/verify/saved');
      expect(backend.transactions, hasLength(1));
      final ids = {
        for (final r in backend.requestsTo('POST', '/transactions'))
          FakeBackend.bodyOf(r)['clientRequestId'],
      };
      expect(ids, hasLength(1));
    });

    testWidgets('Rescan receipt when the camera fails: seen at once, the '
        'values stay', (tester) async {
      final camera = FakeCamera();
      final container = await pumpApp(
        tester,
        camera: camera,
        ocr: FakeOcr([pharmacyReceipt]),
      );
      await photoAndRead(tester, container);

      camera.failNext = ReceiptCameraFailure.unavailable;
      await tapOn(tester, find.text('Rescan receipt'));
      expect(locationOf(container), '/verify/receipt/check');
      expectInView(tester, find.text('Camera not available'));
      expect(valueOf(tester, 'Purchase amount'), '₱470.00');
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
        if (recorded) backend.saveTransaction(o);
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
        expect(valueOf(tester, 'Purchase amount'), '₱470.00');
        expect(valueOf(tester, 'Discount'), '− ₱83.93');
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

    testWidgets('its photo is gone and the server never got it: says so, '
        'and the card can continue', (tester) async {
      final (backend, _) = await saveWithoutAnswer(tester, recorded: false);
      final container = await pumpApp(
        tester,
        backend: backend,
        reopened: true,
        photoGone: true,
      );
      await verifyTyped(tester, container, validScId);
      await tapOn(tester, find.text('Finish saving'));

      expect(locationOf(container), '/verify/result');
      expect(
        find.textContaining('its photo is no longer on this phone'),
        findsOneWidget,
      );
      expect(backend.transactions, isEmpty);
      expect(find.text(offerTitle), findsNothing);
      expect(find.text('Continue to transaction'), findsOneWidget);
    });

    testWidgets('values reported as wrong are not shown in the offer', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['POST /transactions'] = offline;
      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([misreadReceipt, misreadReceipt]),
      );
      await photoAndRead(tester, container);
      await tapOn(tester, find.text('Rescan receipt'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Still wrong? Save for review'));
      await tapOn(tester, find.text('Save for review'));

      await verifyTyped(tester, container, validScId);
      expect(find.text(offerTitle), findsOneWidget);
      expect(valueOf(tester, 'Purchase amount'), 'For review');
      expect(allText(tester), isNot(contains('970.00')));

      backend.routes.clear();
      await tapOn(tester, find.text('Finish saving'));
      expect(locationOf(container), '/verify/saved');
      expect(find.text('Needs review'), findsWidgets);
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

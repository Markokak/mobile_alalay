import 'dart:async';

import 'package:alalay_beneficiary/features/auth/data/qr_scanner_service.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

// Activation with the printed card, the PIN every 7 days, one phone per
// account and deactivated accounts, in the real app with a fake backend and
// a fake camera.

const checkPath = '/auth/activation/check';
const activatePath = '/auth/activation';
const pinPath = '/beneficiary/pin';

/// The name on the sample card, shown only after activation.
const cardholderName = 'SAMPLE Rosa Dela Cruz';

Future<void> toBackground(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

Future<void> toForeground(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await settle(tester);
}

/// The phone's own back button.
Future<void> phoneBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

Future<String?> savedToken() =>
    const FlutterSecureStorage().read(key: 'auth.token');

/// Every answer about the cardholder is this error.
void refuseEverything(FakeBackend backend, ResponseBody Function() answer) {
  for (final path in backend.routes.keys.toList()) {
    if (!path.startsWith('/auth') && path != pinPath) {
      backend.routes[path] = (_) => answer();
    }
  }
}

/// A PIN that becomes due while the app is open.
class _DueLater extends AuthSession {
  _DueLater() : super(pinDueAt: DateTime.utc(2099));

  bool due = false;

  @override
  bool pinDue([DateTime? now]) => due;
}

void main() {
  tearDown(() => Intl.defaultLocale = null);

  late FakeBackend backend;
  late FakeScanner scanner;

  setUp(() {
    backend = FakeBackend();
    scanner = FakeScanner();
  });

  /// The app on a phone that is not signed in.
  Future<ProviderContainer> newPhone(
    WidgetTester tester, {
    SignedOutReason? signedOut,
  }) => pumpApp(
    tester,
    backend: backend,
    scanner: scanner,
    signedIn: false,
    signedOut: signedOut,
    size: const Size(360, 1400),
  );

  /// The app on the cardholder's phone.
  Future<ProviderContainer> signedInPhone(
    WidgetTester tester, {
    AuthSession? session,
  }) => pumpApp(
    tester,
    backend: backend,
    session: session,
    size: const Size(360, 2400),
  );

  group('activation', () {
    testWidgets('scan the card, accept the privacy notice, make a PIN', (
      tester,
    ) async {
      final c = await newPhone(tester);
      expect(find.text('Welcome to ALALAY'), findsOneWidget);
      expect(backend.paths, isEmpty);

      await tapOn(tester, find.text('Scan my card'));
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(scanner.running, isTrue);

      await scanCard(
        tester,
        c,
        'https://alalay.example/?id=$sampleCard&n=Rosa',
      );
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.text('Your privacy'), findsOneWidget);
      expect(scanner.running, isFalse);

      await acceptConsent(tester);
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Make your PIN'), findsOneWidget);

      // Before the consent is recorded: only the ID number went out, and
      // nothing about the person came back.
      expect(backend.paths, [checkPath]);
      expect(backend.requestsTo(checkPath).single.data, {
        'idNumber': sampleCard,
      });
      expect(find.textContaining('Rosa'), findsNothing);
      expect(find.textContaining('SC-'), findsNothing);
      expect(await savedToken(), isNull);

      await typePin(tester, samplePin, samplePin);
      await tapOn(tester, find.text('Activate my account'));
      expect(backend.requestsTo(activatePath).single.data, {
        'idNumber': sampleCard,
        'consent': true,
        'pin': samplePin,
      });
      expect(locationOf(c), '/home');
      expect(find.text(cardholderName), findsOneWidget);
      expect(find.text('₱300.10'), findsOneWidget);
      final profile = backend.requestsTo('/beneficiary/profile').last;
      expect(
        profile.headers['Authorization'],
        'Bearer header.payload.signature',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a QR code that is not from a card is not sent anywhere', (
      tester,
    ) async {
      final c = await newPhone(tester);
      await scanCard(tester, c, 'https://example.com/menu');
      expect(find.text('This is not the QR code of a card'), findsOneWidget);
      expect(scanner.running, isFalse);
      expect(backend.paths, isEmpty);

      await tapOn(tester, find.text('Scan again'));
      expect(find.text('This is not the QR code of a card'), findsNothing);
      await scanCard(tester, c);
      expect(find.text('Your privacy'), findsOneWidget);
    });

    for (final (status, code, card, title, help) in [
      (
        422,
        'CARD_NOT_REGISTERED',
        sampleCard,
        'This card is not registered',
        'If you did, contact OSCA.',
      ),
      (
        422,
        'CARD_INACTIVE',
        sampleCard,
        'Your card is inactive',
        'only with an active card. Contact OSCA.',
      ),
      (
        422,
        'CARD_REVOKED',
        'PWD-DEMO-2210-5566',
        'Your card was revoked',
        'only with an active card. Contact PDAO.',
      ),
      (
        403,
        'ACCOUNT_DEACTIVATED',
        sampleCard,
        'Your account is deactivated',
        'The office turned off your account',
      ),
    ]) {
      testWidgets('$code: says why, when scanned and at the last step', (
        tester,
      ) async {
        final c = await newPhone(tester);
        backend.routes[checkPath] = (_) => errorBody(status, code);
        await scanCard(tester, c, card);
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining(help), findsOneWidget);
        expect(find.text('Your privacy'), findsNothing);

        // The card changed after it was scanned.
        backend.routes[checkPath] = (_) => noContent();
        backend.routes[activatePath] = (_) => errorBody(status, code);
        await tapOn(tester, find.text('Scan again'));
        await scanCard(tester, c, card);
        await acceptConsent(tester);
        await typePin(tester, samplePin, samplePin);
        await tapOn(tester, find.text('Activate my account'));
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining(help), findsOneWidget);
        expect(locationOf(c), '/activate');
        expect(await savedToken(), isNull);
      });
    }

    testWidgets('no connection: says so and can be tried again', (
      tester,
    ) async {
      final c = await newPhone(tester);
      backend.routes[checkPath] = offline;
      backend.routes[activatePath] = offline;
      await scanCard(tester, c);
      expect(find.textContaining('Could not reach ALALAY'), findsOneWidget);

      backend.routes[checkPath] = (_) => noContent();
      await tapOn(tester, find.text('Scan again'));
      await scanCard(tester, c);
      await acceptConsent(tester);
      await typePin(tester, samplePin, samplePin);
      await tapOn(tester, find.text('Activate my account'));
      expect(find.textContaining('Could not reach ALALAY'), findsOneWidget);

      // What was typed is still there.
      backend.routes[activatePath] = (_) => jsonBody(201, activationJson());
      await tapOn(tester, find.text('Activate my account'));
      expect(locationOf(c), '/home');
    });

    testWidgets('while a card is checked, other codes are ignored', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      backend.routes[checkPath] = (_) => answer.future;
      final c = await newPhone(tester);
      await scanCard(tester, c);
      expect(find.text('Checking the card…'), findsOneWidget);
      expect(scanner.running, isFalse);
      await scanCard(tester, c, 'PWD-DEMO-2210-5566');
      expect(backend.requestsTo(checkPath), hasLength(1));

      answer.complete(noContent());
      await settle(tester);
      expect(find.text('Your privacy'), findsOneWidget);
    });

    testWidgets('nothing goes on without the consent', (tester) async {
      final c = await newPhone(tester);
      await scanCard(tester, c);
      await tapOn(tester, find.text('Continue'));
      expect(
        find.text('Read and accept the privacy notice to continue.'),
        findsOneWidget,
      );
      expect(find.text('Step 2 of 3'), findsOneWidget);

      // The notice can be read first; the answer is kept.
      await tapOn(tester, find.byType(Checkbox));
      await tapOn(tester, find.text('Read the privacy notice'));
      expect(locationOf(c), '/privacy');
      await phoneBack(tester);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      await tapOn(tester, find.text('Continue'));
      expect(find.text('Step 3 of 3'), findsOneWidget);
    });

    testWidgets('the PIN has 6 numbers and is typed twice', (tester) async {
      final c = await newPhone(tester);
      await scanCard(tester, c);
      await acceptConsent(tester);
      Iterable<TextField> boxes() =>
          tester.widgetList<TextField>(find.byType(TextField));
      expect(boxes().map((b) => b.obscureText), [true, true]);

      await typePin(tester, '4829', '4829');
      await tapOn(tester, find.text('Activate my account'));
      expect(find.text('Type all 6 numbers of the PIN.'), findsOneWidget);

      await typePin(tester, samplePin, '482916');
      await tapOn(tester, find.text('Activate my account'));
      expect(find.text('The two PINs are not the same.'), findsOneWidget);
      expect(backend.requestsTo(activatePath), isEmpty);

      await typePin(tester, '48-29 15x7');
      expect(boxes().first.controller?.text, samplePin);
      await tapOn(tester, find.byTooltip('Show the PIN'));
      expect(boxes().map((b) => b.obscureText), [false, false]);
      await tapOn(tester, find.byTooltip('Hide the PIN'));
      expect(boxes().map((b) => b.obscureText), [true, true]);
    });

    testWidgets('going back goes one step back; another card asks for the '
        'consent again', (tester) async {
      final c = await newPhone(tester);
      await scanCard(tester, c);
      await acceptConsent(tester);

      await phoneBack(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      await phoneBack(tester);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(scanner.running, isTrue);

      await scanCard(tester, c, 'PWD-DEMO-2210-5566');
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      await phoneBack(tester);
      await phoneBack(tester);
      expect(locationOf(c), '/start');
      expect(scanner.running, isFalse);
    });

    testWidgets('camera not allowed: says how, and starts after it is allowed '
        'in the phone settings', (tester) async {
      scanner.failure = CameraFailure.notAllowed;
      await newPhone(tester);
      await tapOn(tester, find.text('Scan my card'));
      expect(find.text('The camera is not allowed'), findsOneWidget);

      // The phone's own question covers the app for a moment.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(find.text('The camera is not allowed'), findsOneWidget);
      expect(scanner.starts, 1);

      await tapOn(tester, find.text('Try again'));
      expect(scanner.starts, 2);
      expect(find.text('The camera is not allowed'), findsOneWidget);

      await toBackground(tester);
      scanner.failure = null;
      await toForeground(tester);
      expect(find.text('The camera is not allowed'), findsNothing);
      expect(scanner.running, isTrue);
    });

    testWidgets('the camera stops in the background', (tester) async {
      await newPhone(tester);
      await tapOn(tester, find.text('Scan my card'));
      await toBackground(tester);
      expect(scanner.running, isFalse);
      await toForeground(tester);
      expect(scanner.running, isTrue);
    });
  });

  group('PIN every 7 days', () {
    testWidgets('when due, nothing is shown or asked for before the PIN', (
      tester,
    ) async {
      final c = await signedInPhone(tester, session: pinDueSession);
      expect(locationOf(c), '/unlock');
      for (final path in ['/home', '/card', '/history', '/profile', '/start']) {
        routerOf(c).go(path);
        await settle(tester, frames: 3);
        expect(locationOf(c), '/unlock', reason: path);
      }
      expect(backend.paths, isEmpty);
      expect(find.textContaining('Rosa'), findsNothing);

      await tapOn(tester, find.text('Open ALALAY'));
      expect(find.text('Type all 6 numbers of the PIN.'), findsOneWidget);
      expect(backend.paths, isEmpty);

      await typePin(tester, samplePin);
      await tapOn(tester, find.text('Open ALALAY'));
      expect(backend.requestsTo(pinPath).single.data, {'pin': samplePin});
      expect(locationOf(c), '/home');
      expect(find.text(cardholderName), findsOneWidget);
    });

    testWidgets('asked when the app comes back and the 7 days have passed', (
      tester,
    ) async {
      final session = _DueLater();
      final c = await signedInPhone(tester, session: session);
      await toBackground(tester);
      await toForeground(tester);
      expect(locationOf(c), '/home');

      await toBackground(tester);
      session.due = true;
      await toForeground(tester);
      expect(locationOf(c), '/unlock');
      expect(find.text(cardholderName), findsNothing);
    });

    testWidgets('asked when the server says so, once', (tester) async {
      refuseEverything(backend, () => errorBody(403, 'PIN_REQUIRED'));
      final c = await signedInPhone(tester);
      expect(locationOf(c), '/unlock');
      final asked = backend.paths.length;
      await settle(tester, frames: 30);
      expect(backend.paths, hasLength(asked));

      final fresh = FakeBackend();
      backend.routes.addAll(fresh.routes);
      await typePin(tester, samplePin);
      await tapOn(tester, find.text('Open ALALAY'));
      expect(locationOf(c), '/home');
      expect(find.text(cardholderName), findsOneWidget);
      expect(find.text('₱300.10'), findsOneWidget);
      expect(find.text('SAMPLE: Free flu vaccines'), findsOneWidget);
    });

    testWidgets('wrong, locked and no connection', (tester) async {
      final c = await signedInPhone(tester, session: pinDueSession);
      Future<void> enter(Object Function(RequestOptions) answer) async {
        backend.routes[pinPath] = answer;
        await typePin(tester, '000000');
        await tapOn(tester, find.text('Open ALALAY'));
      }

      String typed() =>
          tester.widget<TextField>(find.byType(TextField)).controller!.text;

      await enter(
        (_) => errorBody(401, 'PIN_INVALID', {'attemptsRemaining': 4}),
      );
      expect(find.text('Wrong PIN. You have 4 tries left.'), findsOneWidget);
      expect(typed(), isEmpty);

      await enter(
        (_) => errorBody(423, 'PIN_LOCKED', {'retryAfterSeconds': 841}),
      );
      expect(
        find.text('Too many wrong tries. Try again in 15 minutes.'),
        findsOneWidget,
      );

      await enter(offline);
      expect(find.textContaining('Could not reach ALALAY'), findsOneWidget);
      expect(typed(), '000000');
      expect(locationOf(c), '/unlock');
      expect(await savedToken(), isNotNull);
    });

    testWidgets('forgotten: log out, then activate again with the card', (
      tester,
    ) async {
      final c = await signedInPhone(tester, session: pinDueSession);
      await tapOn(tester, find.text('I forgot my PIN'));
      expect(find.text('Forgot your PIN?'), findsOneWidget);
      await tapOn(tester, find.text('Cancel'));
      expect(locationOf(c), '/unlock');
      expect(await savedToken(), isNotNull);

      await tapOn(tester, find.text('I forgot my PIN'));
      await tapOn(tester, find.text('Continue'));
      expect(locationOf(c), '/start');
      expect(find.text('You were logged out'), findsNothing);
      expect(await savedToken(), isNull);
      expect(backend.paths, isEmpty);
    });
  });

  group('signed out by the server', () {
    for (final (code, reason, title, help) in [
      (
        'SIGNED_OUT_OTHER_PHONE',
        SignedOutReason.otherPhone,
        'This phone was logged out',
        'Your account was activated on another phone.',
      ),
      (
        'ACCOUNT_DEACTIVATED',
        SignedOutReason.deactivated,
        'Your account is deactivated',
        'The office turned off your account',
      ),
      (
        'TOKEN_INVALID',
        SignedOutReason.ended,
        'You were logged out',
        'Scan your printed card to use the app again.',
      ),
    ]) {
      testWidgets('$code: says why, also after a restart', (tester) async {
        refuseEverything(backend, () => errorBody(401, code));
        final c = await signedInPhone(tester);
        expect(locationOf(c), '/start');
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining(help), findsOneWidget);
        expect(await savedToken(), isNull);

        // No other page opens.
        routerOf(c).go('/home');
        await settle(tester);
        expect(locationOf(c), '/start');

        await newPhone(tester, signedOut: reason);
        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('the same when the PIN was due', (tester) async {
      backend.routes[pinPath] = (_) => errorBody(401, 'SIGNED_OUT_OTHER_PHONE');
      final c = await signedInPhone(tester, session: pinDueSession);
      await typePin(tester, samplePin);
      await tapOn(tester, find.text('Open ALALAY'));
      expect(locationOf(c), '/start');
      expect(find.text('This phone was logged out'), findsOneWidget);
    });

    testWidgets('the message is gone after activating again', (tester) async {
      final c = await newPhone(tester, signedOut: SignedOutReason.otherPhone);
      expect(find.text('This phone was logged out'), findsOneWidget);
      await scanCard(tester, c);
      await acceptConsent(tester);
      await typePin(tester, samplePin, samplePin);
      await tapOn(tester, find.text('Activate my account'));
      expect(locationOf(c), '/home');

      routerOf(c).go('/profile/settings');
      await settle(tester);
      await tapOn(tester, find.byIcon(Icons.logout));
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Log Out'),
        ),
      );
      expect(locationOf(c), '/start');
      expect(find.text('This phone was logged out'), findsNothing);
      expect(find.text('You were logged out'), findsNothing);
      expect(await savedToken(), isNull);
    });
  });
}

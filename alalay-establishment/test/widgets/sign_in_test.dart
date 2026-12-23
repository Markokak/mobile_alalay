import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/samples.dart';
import '../helpers/test_app.dart';

void main() {
  group('Sign in (FR-19): store account, then the cashier on duty', () {
    testWidgets('demo mode accepts arbitrary non-empty credentials offline', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        signedIn: false,
        demoMode: true,
        useDemoApi: true,
      );

      expect(find.textContaining('DEMO MODE'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'anything');
      await tester.enterText(find.byType(TextFormField).at(1), 'any-password');
      await tapOn(tester, find.text('Sign in'));

      expect(locationOf(container), '/cashier');
      await tester.enterText(find.byType(TextFormField), 'Demo Cashier');
      await settle(tester);
      await tapOn(tester, find.text('Proceed'));

      expect(locationOf(container), '/home');
      expect(find.textContaining('SAMPLE Botika Demo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('signs in, then the cashier types his or her name', (
      tester,
    ) async {
      final backend = FakeBackend();
      final container = await pumpApp(
        tester,
        backend: backend,
        signedIn: false,
      );

      // Step 1: the establishment account.
      expect(locationOf(container), '/login');
      expect(find.text('Sign in to your store'), findsOneWidget);
      expect(find.text('Step 1 of 2'), findsOneWidget);

      await tapOn(tester, find.text('Sign in'));
      expect(find.text('Enter the username.'), findsOneWidget);
      expect(find.text('Enter the password.'), findsOneWidget);
      expect(backend.requestsTo('POST', '/auth/login'), isEmpty);

      await tester.enterText(find.byType(TextFormField).at(0), 'sample.store');
      await tester.enterText(find.byType(TextFormField).at(1), 'test-pass');
      await tapOn(tester, find.text('Sign in'));

      final login = backend.requestsTo('POST', '/auth/login');
      expect(login, hasLength(1));
      expect(FakeBackend.bodyOf(login.single)['username'], 'sample.store');

      // Step 2: "Who is on duty?", with one field for the name.
      expect(locationOf(container), '/cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text('SAMPLE Botika · Test Branch'), findsOneWidget);
      expect(find.text('Enter your full name'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      await tapOn(tester, find.text('Proceed'));
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(locationOf(container), '/cashier');

      await tester.enterText(find.byType(TextFormField), '  $cashierBen  ');
      await settle(tester);
      await tapOn(tester, find.text('Proceed'));
      expect(locationOf(container), '/home');
      // Without the spaces around it.
      expect(find.text(cashierBen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the name can have up to 60 characters, and only spaces are '
        'not a name', (tester) async {
      final container = await pumpApp(tester, cashier: null);
      Future<void> submit(String name) async {
        await tester.enterText(find.byType(TextFormField), name);
        // With the keyboard's own button.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester);
      }

      await submit('   ');
      expect(find.text('Enter your full name.'), findsOneWidget);
      await submit('A' * 61);
      expect(find.text('Use 60 characters or fewer.'), findsOneWidget);
      expect(locationOf(container), '/cashier');
      await submit('A' * 60);
      expect(locationOf(container), '/home');
    });

    testWidgets('the name stays after the app is closed, and goes with every '
        'save', (tester) async {
      final backend = FakeBackend();
      await pumpApp(tester, backend: backend, cashier: null);
      await tester.enterText(find.byType(TextFormField), cashierBen);
      await settle(tester);
      await tapOn(tester, find.text('Proceed'));

      final container = await pumpApp(
        tester,
        backend: backend,
        ocr: FakeOcr([pharmacyReceipt]),
        reopened: true,
      );
      expect(locationOf(container), '/home');
      expect(find.text(cashierBen), findsOneWidget);

      await verifyTyped(tester, container, validScId);
      await tapOn(tester, find.text('Continue to transaction'));
      await tapOn(tester, find.text('Take photo'));
      await tapOn(tester, find.text('Read receipt'));
      await tapOn(tester, find.text('Save Transaction'));
      final sent = backend.requestsTo('POST', '/transactions').single;
      expect(FakeBackend.bodyOf(sent)['cashierName'], cashierBen);
    });

    testWidgets('a wrong password says so and stays on step 1', (tester) async {
      final backend = FakeBackend();
      backend.routes['POST /auth/login'] = (_) =>
          jsonBody(401, errorJson('INVALID_CREDENTIALS'));
      final container = await pumpApp(
        tester,
        backend: backend,
        signedIn: false,
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'sample.store');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
      await tapOn(tester, find.text('Sign in'));

      expect(find.text('Could not sign in'), findsOneWidget);
      expect(find.text('Wrong username or password.'), findsOneWidget);
      expect(locationOf(container), '/login');
    });

    testWidgets('signed in without a cashier opens step 2; another store '
        'account can be used from there', (tester) async {
      final container = await pumpApp(tester, cashier: null);
      expect(locationOf(container), '/cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);

      await tapOn(tester, find.text('Use another store account'));
      expect(locationOf(container), '/login');
    });

    testWidgets('at the largest text, each problem is brought into view', (
      tester,
    ) async {
      // This page has no fixed header: a message must not stop under the
      // phone's status bar.
      tester.view.padding = const FakeViewPadding(top: 40 * 3);
      final backend = FakeBackend();
      backend.routes['POST /auth/login'] = (_) =>
          jsonBody(401, errorJson('INVALID_CREDENTIALS'));
      final container = await pumpApp(
        tester,
        backend: backend,
        signedIn: false,
        textScale: 2.0,
      );

      await tapOn(tester, find.text('Sign in'));
      expectInView(tester, find.text('Enter the username.'));

      await tester.enterText(find.byType(TextFormField).at(0), 'sample.store');
      await settle(tester);
      await tapOn(tester, find.text('Sign in'));
      expectInView(tester, find.text('Enter the password.'));

      await tester.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
      await settle(tester);
      await tapOn(tester, find.text('Sign in'));
      expectInView(tester, find.text('Could not sign in'));
      expectInView(tester, find.text('Wrong username or password.'));

      // The same for step 2.
      backend.routes.clear();
      await tapOn(tester, find.text('Sign in'));
      expect(locationOf(container), '/cashier');
      await tapOn(tester, find.text('Proceed'));
      expectInView(tester, find.text('Enter your full name.'));
    });
  });
}

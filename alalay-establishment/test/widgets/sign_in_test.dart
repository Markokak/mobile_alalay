import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

void main() {
  group('Sign in (FR-19): store account, then the cashier on duty', () {
    testWidgets('signs in, then the cashier is chosen from the list', (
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

      // Step 2: "Who is on duty?" with names from the API, not typed.
      expect(locationOf(container), '/select-cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text(cashierAna['name']!), findsOneWidget);
      expect(find.text(cashierBen['name']!), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(
        backend.requestsTo('GET', '/establishments/$estId/cashiers'),
        isNotEmpty,
      );

      await tapOn(tester, find.text('Proceed'));
      expect(find.text('Choose your name first.'), findsOneWidget);
      expect(locationOf(container), '/select-cashier');

      await tapOn(tester, find.text(cashierBen['name']!));
      await tapOn(tester, find.text('Proceed'));
      expect(locationOf(container), '/home');
      expect(find.text(cashierBen['name']!), findsOneWidget);
      expect(tester.takeException(), isNull);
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

    testWidgets('signed in without a cashier opens step 2', (tester) async {
      final container = await pumpApp(tester, cashier: null);
      expect(locationOf(container), '/select-cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);
    });

    testWidgets('step 2 without a connection says so; Try again loads the '
        'names', (tester) async {
      final backend = FakeBackend();
      backend.routes['GET /establishments/$estId/cashiers'] = offline;
      await pumpApp(tester, backend: backend, cashier: null);

      expect(find.text('You are offline'), findsOneWidget);
      // Not "No cashiers yet": the store may have cashiers.
      expect(find.text('No cashiers yet'), findsNothing);
      expect(find.text('Add cashier'), findsNothing);

      backend.routes.clear();
      await tapOn(tester, find.text('Try again'));
      expect(find.text(cashierAna['name']!), findsOneWidget);
      expect(find.text('You are offline'), findsNothing);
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
      expect(locationOf(container), '/select-cashier');
      await tapOn(tester, find.text('Proceed'));
      expectInView(tester, find.text('Choose your name first.'));
    });
  });
}

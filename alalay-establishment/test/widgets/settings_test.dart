import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/features/settings/data/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

Future<ProviderContainer> openSettings(WidgetTester tester) async {
  final container = await pumpApp(tester);
  routerOf(container).go('/settings');
  await settle(tester);
  return container;
}

void main() {
  group('Settings (FR-26)', () {
    testWidgets('account, cashier on duty and establishment from the API', (
      tester,
    ) async {
      await openSettings(tester);

      // Section labels are shown in capitals.
      expect(find.text('CASHIER ACCOUNT'), findsOneWidget);
      expect(find.text(cashierAna), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('sample.store'), findsOneWidget);

      await scrollToEnd(tester);
      expect(find.text('ESTABLISHMENT DETAILS'), findsOneWidget);
      expect(find.text('SAMPLE Botika'), findsOneWidget);
      expect(find.text('Test Branch'), findsOneWidget);
      expect(find.text('BR-TEST-01'), findsOneWidget);
      expect(find.text('Pharmacy'), findsOneWidget);

      // Not in the API, so left out.
      final text = allText(tester);
      for (final missing in [
        'Cashier ID',
        'Lane',
        'Shift',
        'Cashier since',
        'Address',
        'TIN',
      ]) {
        expect(text, isNot(contains(missing)));
      }
    });

    testWidgets('display language switches to Filipino and is saved', (
      tester,
    ) async {
      final container = await openSettings(tester);
      expect(find.text('Transactions'), findsOneWidget);

      await tapOn(tester, find.text('Filipino'));
      expect(find.text('Transaksyon'), findsOneWidget);
      expect(find.text('I-verify'), findsOneWidget);
      expect(find.text('WIKA NG APP'), findsOneWidget);
      expect(
        container
            .read(localStorageProvider)
            .getString(SettingsRepository.languageKey),
        'fil',
      );

      await tapOn(tester, find.text('English'));
      expect(find.text('Transactions'), findsOneWidget);
    });

    testWidgets('no cashier list and no store PIN', (tester) async {
      await openSettings(tester);
      await scrollToEnd(
        tester,
        onStep: () {
          expect(find.textContaining('Cashier list'), findsNothing);
          expect(find.textContaining('PIN'), findsNothing);
        },
      );
    });

    testWidgets('Change cashier: the next cashier types his or her name', (
      tester,
    ) async {
      final container = await openSettings(tester);
      await tapOn(tester, find.text('Change cashier'));
      expect(locationOf(container), '/cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);
      expect(find.text('On duty now: $cashierAna'), findsOneWidget);
      // The next cashier starts with an empty field.
      expect(fieldText(tester, 0), isEmpty);

      await tester.enterText(find.byType(TextFormField), '  $cashierBen ');
      await settle(tester);
      await tapOn(tester, find.text('Proceed'));
      expect(locationOf(container), '/settings');
      expect(find.text(cashierBen), findsOneWidget);
      expect(find.text(cashierAna), findsNothing);
    });

    testWidgets('going back from Change cashier keeps the cashier', (
      tester,
    ) async {
      final container = await openSettings(tester);
      await tapOn(tester, find.text('Change cashier'));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(locationOf(container), '/settings');
      expect(find.text(cashierAna), findsOneWidget);
    });

    testWidgets('log out asks first, then returns to sign in', (tester) async {
      final container = await openSettings(tester);
      await tapOn(tester, find.text('Log out'));
      expect(find.text('Log out?'), findsOneWidget);

      await tapOn(tester, find.text('Cancel'));
      expect(find.text('Log out?'), findsNothing);
      expect(locationOf(container), '/settings');

      await tapOn(tester, find.text('Log out'));
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Log out'),
        ),
      );
      expect(locationOf(container), '/login');
      // The next sign-in asks for the cashier's name again.
      expect(await storedOnPhone(), isNot(contains(cashierAna)));
    });
  });
}

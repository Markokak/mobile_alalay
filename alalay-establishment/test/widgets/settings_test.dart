import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/features/settings/data/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

Future<ProviderContainer> openSettings(
  WidgetTester tester, {
  FakeBackend? backend,
  double textScale = 1.0,
}) async {
  final container = await pumpApp(
    tester,
    backend: backend,
    textScale: textScale,
  );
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
      expect(find.text(cashierAna['name']!), findsOneWidget);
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

    testWidgets('the cashier list opens only after the store PIN', (
      tester,
    ) async {
      final backend = FakeBackend();
      final container = await openSettings(tester, backend: backend);

      await tapOn(tester, find.text('Cashier list'));
      expect(find.text('Enter the store PIN'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '0000',
      );
      await tapOn(tester, find.text('Confirm'));
      expect(find.text('Wrong PIN. 4 tries left.'), findsOneWidget);
      expect(locationOf(container), '/settings');

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '1234',
      );
      await tapOn(tester, find.text('Confirm'));
      expect(locationOf(container), '/settings/cashiers');
      expect(find.text(cashierBen['name']!), findsOneWidget);
    });

    testWidgets('a cashier list that was not saved: seen at once, also at the '
        'largest text', (tester) async {
      final backend = FakeBackend()
        ..cashiers = [
          for (var i = 1; i <= 8; i++)
            {'id': 'cashier-$i', 'name': 'SAMPLE Cashier $i'},
        ];
      backend.routes['POST /establishments/$estId/cashiers'] = offline;
      await openSettings(tester, backend: backend, textScale: 2.0);
      await tapOn(tester, find.text('Cashier list'));
      await tester.enterText(find.byType(TextField).last, '1234');
      await tapOn(tester, find.text('Confirm'));

      await tapOn(tester, find.text('Add cashier'));
      await tester.enterText(find.byType(TextField).last, 'SAMPLE New Name');
      await settle(tester);
      await tapOn(tester, find.text('Save'));
      expect(find.text('SAMPLE New Name'), findsOneWidget);

      await tapOn(tester, find.text('Save changes'));
      expectInView(tester, find.text('Not saved'));
    });

    testWidgets('Change cashier picks someone else from the list', (
      tester,
    ) async {
      final container = await openSettings(tester);
      await tapOn(tester, find.text('Change cashier'));
      expect(locationOf(container), '/select-cashier');
      expect(find.text('Who is on duty?'), findsOneWidget);

      await tapOn(tester, find.text(cashierBen['name']!));
      await tapOn(tester, find.text('Proceed'));
      expect(locationOf(container), '/settings');
      expect(find.text(cashierBen['name']!), findsOneWidget);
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
    });
  });
}

import 'package:alalay_beneficiary/features/announcements/domain/announcement.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/profile/presentation/my_card_screen.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../fixtures.dart';
import '../helpers/test_app.dart';

/// Screen tests run the real app with sample answers from a fake backend.
/// The test font draws every letter as a full square, wider than
/// Montserrat, so a screen that fits here also fits on a phone.
void main() {
  tearDown(() => Intl.defaultLocale = null);

  group('Home', () {
    testWidgets('shows the total, latest discounts and announcements', (
      tester,
    ) async {
      await pumpApp(tester, size: const Size(360, 2400));

      expect(find.text('SAMPLE Rosa Dela Cruz'), findsOneWidget);
      expect(find.text('Your card is valid'), findsOneWidget);
      expect(find.text('₱300.10'), findsOneWidget);
      expect(find.text('from 2 purchases'), findsOneWidget);
      expect(find.text('Saved ₱250.10'), findsOneWidget);
      expect(find.text('SAMPLE: Free flu vaccines'), findsOneWidget);
      expect(find.textContaining('See all transactions'), findsOneWidget);
      expect(find.textContaining('See all announcements'), findsOneWidget);
      expect(find.text('Participating stores'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an inactive card uses the warning notice, not "pending"', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['/beneficiary/profile'] = (_) => {
        'role': 'cardholder',
        'cardholder': profileJson(status: 'inactive'),
      };
      await pumpApp(tester, backend: backend, size: const Size(360, 2400));

      expect(find.text('Your card is inactive'), findsOneWidget);
      expect(find.textContaining('Contact OSCA'), findsOneWidget);
      expect(find.textContaining('ending'), findsNothing);
    });

    testWidgets('a purchase without amounts is not shown as ₱0.00', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['/beneficiary/transactions'] = (_) =>
          pageJson([unconfirmedJson(), transactionJson()]);
      backend.routes['/beneficiary/savings-summary'] = (_) =>
          savingsSummaryJson(withoutAmountCount: 1);
      await pumpApp(tester, backend: backend, size: const Size(360, 2400));

      expect(find.text('₱300.10'), findsOneWidget);
      expect(find.text('from 2 purchases'), findsOneWidget);
      expect(
        find.text('1 purchase under review is not in this total.'),
        findsOneWidget,
      );
      expect(find.text('Discount not yet confirmed'), findsOneWidget);
      expect(find.text('Saved ₱250.10'), findsOneWidget);
      expect(find.textContaining('₱0.00'), findsNothing);
    });

    testWidgets('only purchases under review: not "No purchases yet"', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['/beneficiary/transactions'] = (_) =>
          pageJson([unconfirmedJson()]);
      backend.routes['/beneficiary/savings-summary'] = (_) =>
          emptySummaryJson(withoutAmountCount: 1);
      final c = await pumpApp(
        tester,
        backend: backend,
        size: const Size(360, 2400),
      );
      expect(
        find.text('1 purchase under review is not in this total.'),
        findsOneWidget,
      );
      expect(find.text('No purchases yet'), findsNothing);

      routerOf(c).go('/history');
      await settle(tester);
      expect(
        find.text('1 purchase under review is not in this total.'),
        findsOneWidget,
      );
      expect(find.text('No purchases'), findsNothing);
    });
  });

  group('My Card', () {
    Future<void> openCard(
      WidgetTester tester,
      Map<String, dynamic> card,
    ) async {
      final backend = FakeBackend();
      backend.routes['/beneficiary/profile'] = (_) => {
        'role': 'cardholder',
        'cardholder': card,
      };
      final c = await pumpApp(
        tester,
        backend: backend,
        size: const Size(360, 2400),
      );
      routerOf(c).go('/card');
      await settle(tester);
    }

    testWidgets('shows only the status, the expiry and the masked ID number', (
      tester,
    ) async {
      await openCard(tester, profileJson(expiryDate: '2030-12-31'));

      final texts = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(MyCardScreen),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data);
      expect(texts, [
        'My Card',
        'Card status',
        'Valid',
        'Valid until',
        '31 Dec 2030',
        'ID number',
        'SC-****-****-*041',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a card that cannot be used says why and who to contact', (
      tester,
    ) async {
      for (final (card, badge, title, help) in [
        (
          profileJson(status: 'inactive'),
          'Inactive',
          'Your card is inactive',
          'Contact OSCA',
        ),
        (
          profileJson(status: 'revoked', cardType: 'pwd'),
          'Revoked',
          'Your card was revoked',
          'Contact PDAO',
        ),
        (
          profileJson(expiryDate: '2026-06-30', expired: true),
          'Expired',
          'Your card has expired',
          'Renew it at OSCA',
        ),
      ]) {
        await openCard(tester, card);
        expect(find.text(badge), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining(help), findsOneWidget);
        expect(find.text('Valid until'), findsNothing);
      }
      expect(find.text('Expired on'), findsOneWidget);
    });

    testWidgets('a card without an expiry date says "No expiry"', (
      tester,
    ) async {
      await openCard(tester, profileJson(cardType: 'pwd'));

      expect(find.text('No expiry'), findsOneWidget);
      expect(find.text('PWD-****-****-*566'), findsOneWidget);
    });
  });

  group('History', () {
    testWidgets('store type goes to the server and the total says so', (
      tester,
    ) async {
      final backend = FakeBackend();
      final c = await pumpApp(
        tester,
        backend: backend,
        size: const Size(360, 2400),
      );
      routerOf(c).go('/history');
      await settle(tester);

      expect(
        find.text('Showing 2 transactions · ₱300.10 saved'),
        findsOneWidget,
      );
      await tester.tap(find.text('Filters'));
      await settle(tester);
      await tester.tap(find.text('Pharmacy'));
      await settle(tester);

      final last = backend.adapter.requests.lastWhere(
        (r) => r.path == '/beneficiary/transactions',
      );
      expect(last.queryParameters['businessType'], 'pharmacy');
      expect(
        find.text('The filters do not change this total.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('search runs on the phone over store and reference', (
      tester,
    ) async {
      final c = await pumpApp(tester, size: const Size(360, 2400));
      routerOf(c).go('/history');
      await settle(tester);
      await tester.tap(find.text('Filters'));
      await settle(tester);

      await tester.enterText(find.byType(TextField).first, 'grocery');
      await settle(tester, frames: 8);
      expect(find.text('Showing 1 transaction · ₱50.00 saved'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'ALY-26-0000042');
      await settle(tester, frames: 8);
      expect(
        find.text('Showing 1 transaction · ₱250.10 saved'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'nothing like it');
      await settle(tester, frames: 8);
      expect(find.text('No purchases match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a receipt under review shows no amounts and adds nothing', (
      tester,
    ) async {
      final backend = FakeBackend();
      backend.routes['/beneficiary/transactions'] = (_) =>
          pageJson([unconfirmedJson(), transactionJson()]);
      backend.routes['/beneficiary/savings-summary'] = (_) =>
          savingsSummaryJson(withoutAmountCount: 1);
      final c = await pumpApp(
        tester,
        backend: backend,
        size: const Size(360, 2400),
      );
      routerOf(c).go('/history');
      await settle(tester);

      expect(
        find.text('Showing 2 transactions · ₱250.10 saved'),
        findsOneWidget,
      );
      expect(
        find.text('1 purchase under review is not in this total.'),
        findsOneWidget,
      );
      expect(find.text('Not yet confirmed'), findsOneWidget);

      await tapOn(tester, find.textContaining('View Details'));
      expect(find.text('Under review'), findsWidgets);
      expect(find.textContaining('will read the amounts'), findsOneWidget);
      // Purchase amount, discount, discount type and items.
      expect(find.text('Not yet confirmed'), findsNWidgets(4));
      expect(find.text('Discount received'), findsOneWidget);
      expect(find.textContaining('₱'), findsNothing);
      expect(find.text('No item types recorded'), findsNothing);

      await tapOn(tester, find.text('View Receipt'));
      expect(find.text('This is not an official receipt.'), findsOneWidget);
      expect(find.text('Not yet confirmed'), findsNWidgets(3));
      expect(find.textContaining('₱'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('details show the saved discount type, never a fixed 20%', (
      tester,
    ) async {
      final c = await pumpApp(tester, size: const Size(360, 2400));
      final fivePercent = BeneficiaryTransaction.fromJson(
        transactionJson(discountType: 'five', discountCentavos: 5000),
      );
      routerOf(c).go('/history/details', extra: fivePercent);
      await settle(tester);

      expect(find.text('Discount (5% BNPC)'), findsOneWidget);
      expect(find.textContaining('20%'), findsNothing);
      expect(find.text('\u2212₱50.00'), findsOneWidget);

      routerOf(c).go('/history/details/receipt', extra: fivePercent);
      await settle(tester);
      expect(find.text('This is not an official receipt.'), findsOneWidget);
      expect(find.textContaining('Cashier'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('every screen fits 360 dp', () {
    final tx = BeneficiaryTransaction.fromJson(
      transactionJson(
        storeName: 'Grocery Demo With A Fairly Long Store Name',
        receiptStatus: 'needsReview',
        discountType: 'mixed',
      ),
    );
    final announcement = Announcement.fromJson(announcementJson());
    final signedInRoutes = <(String, Object?)>[
      ('/home', null),
      ('/card', null),
      ('/history', null),
      ('/history/details', tx),
      ('/history/details/receipt', tx),
      ('/home/transaction', tx),
      ('/home/announcements', null),
      ('/home/announcements/details', announcement),
      ('/home/stores', null),
      ('/profile', null),
      ('/profile/settings', null),
      ('/profile/settings/help', null),
      ('/profile/settings/about', null),
      ('/privacy', null),
    ];
    final variants = <(String, AppSettings, double)>[
      ('standard text', const AppSettings(), 1.0),
      (
        'largest text',
        const AppSettings(textSize: TextSizeOption.largest),
        2.0,
      ),
      (
        'largest text, high contrast',
        const AppSettings(textSize: TextSizeOption.largest, highContrast: true),
        2.0,
      ),
      (
        'largest text, Filipino',
        const AppSettings(
          textSize: TextSizeOption.largest,
          language: AppLanguage.filipino,
        ),
        2.0,
      ),
    ];

    for (final (name, settings, systemScale) in variants) {
      testWidgets('signed-in screens, $name', (tester) async {
        final c = await pumpApp(
          tester,
          settings: settings,
          systemTextScale: systemScale,
        );
        if (systemScale == 2.0) {
          final scale = MediaQuery.textScalerOf(
            tester.element(find.byType(Scaffold).first),
          ).scale(16);
          expect(scale, 32, reason: 'phone 2.0 x Largest, capped at 2.0');
        }

        for (final (path, extra) in signedInRoutes) {
          routerOf(c).go(path, extra: extra);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: path);
          await scrollToEnd(tester);
          expect(tester.takeException(), isNull, reason: '$path, scrolled');
        }

        // The History filters, opened.
        routerOf(c).go('/history');
        await settle(tester);
        await scrollToTop(tester);
        await scrollTo(tester, find.byIcon(Icons.tune));
        await tapOn(tester, find.byIcon(Icons.tune));
        expect(find.byType(TextField), findsOneWidget);
        await scrollToEnd(tester);
        expect(tester.takeException(), isNull, reason: 'history filters');
      });

      testWidgets('activation and PIN, $name', (tester) async {
        Future<void> fits(String page) async {
          expect(tester.takeException(), isNull, reason: page);
          await scrollToEnd(tester);
          expect(tester.takeException(), isNull, reason: '$page, scrolled');
        }

        final c = await pumpApp(
          tester,
          settings: settings,
          systemTextScale: systemScale,
          signedIn: false,
          signedOut: SignedOutReason.otherPhone,
        );
        await fits('start');
        await scanCard(tester, c, 'not a card');
        await fits('scan: not a card');
        await tapOn(tester, find.byType(FilledButton));
        await fits('scan');
        await scanCard(tester, c);
        await fits('consent');
        await acceptConsent(tester);
        await fits('new PIN');
        await tapOn(tester, find.byType(FilledButton));
        await fits('new PIN: nothing typed');

        await pumpApp(
          tester,
          settings: settings,
          systemTextScale: systemScale,
          session: pinDueSession,
        );
        expect(find.byType(TextField), findsOneWidget);
        await fits('PIN');
      });
    }
  });
}

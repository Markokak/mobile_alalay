import 'package:alalay_beneficiary/core/widgets/alalay_bottom_nav.dart';
import 'package:alalay_beneficiary/features/announcements/domain/announcement.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../fixtures.dart';
import '../helpers/broken_texts.dart';
import '../helpers/test_app.dart';

// Every screen, in English and Filipino, on a 360 dp phone, with the app's
// own font: at normal and at the largest text size nothing overflows, no
// word is broken between two lines and no text is cut off. At normal size
// every tap target is at least 48 x 48 and has a label.

/// Opens one screen; [l10n] gives the words in the language under test.
typedef OpenScreen = Future<void> Function(
  WidgetTester tester,
  ProviderContainer container,
  AppLocalizations l10n,
);

class Screen {
  const Screen(this.name, this.open, {this.signedIn = true, this.backend});

  final String name;
  final OpenScreen open;
  final bool signedIn;
  final FakeBackend Function()? backend;
}

FakeBackend withCard(Map<String, dynamic> profile) => FakeBackend()
  ..routes['/beneficiary/profile'] = (_) => {
    'role': 'cardholder',
    'cardholder': profile,
  };

/// No connection from the start, and nothing saved on the phone.
FakeBackend noConnection() {
  final backend = FakeBackend();
  backend.routes.updateAll((_, _) => offline);
  return backend;
}

/// A card that was never used, no announcements and no stores.
FakeBackend nothingYet() => FakeBackend()
  ..routes.addAll({
    '/beneficiary/transactions': (_) => pageJson([]),
    '/announcements': (_) => pageJson([]),
    '/beneficiary/establishments': (_) => pageJson([]),
    '/beneficiary/savings-summary': (_) => emptySummaryJson(),
  });

/// Two of the purchases wait for staff to read their receipts.
FakeBackend waitingForReview() => FakeBackend()
  ..routes.addAll({
    '/beneficiary/transactions': (_) => pageJson([
      unconfirmedJson(),
      transactionJson(),
      unconfirmedJson(id: '665f1c2b9a1e4b0012345698'),
    ]),
    '/beneficiary/savings-summary': (_) =>
        savingsSummaryJson(withoutAmountCount: 2),
  });

final transaction = BeneficiaryTransaction.fromJson(transactionJson());
final underReview = BeneficiaryTransaction.fromJson(
  transactionJson(
    discountType: 'mixed',
    receiptStatus: 'needsReview',
    storeName: 'Grocery Demo With A Fairly Long Store Name',
  ),
);

final unconfirmed = BeneficiaryTransaction.fromJson(unconfirmedJson());

OpenScreen at(String path, [Object? extra]) => (tester, c, l10n) async {
  routerOf(c).go(path, extra: extra);
  await settle(tester);
};

final screens = <Screen>[
  Screen('login', signedIn: false, at('/login')),
  Screen('login: nothing typed', signedIn: false, (tester, c, l10n) async {
    await tapOn(tester, find.text(l10n.loginButton));
  }),
  Screen('activation', signedIn: false, at('/claim')),
  Screen('activation: nothing filled in', signedIn: false, (
    tester,
    c,
    l10n,
  ) async {
    await at('/claim')(tester, c, l10n);
    await tapOn(tester, find.text(l10n.claimButton));
  }),
  Screen('home', at('/home')),
  Screen(
    'home: expired card',
    at('/home'),
    backend: () =>
        withCard(profileJson(expiryDate: '2026-06-30', expired: true)),
  ),
  Screen(
    'home: inactive card',
    at('/home'),
    backend: () => withCard(profileJson(status: 'inactive')),
  ),
  Screen('home: no connection', at('/home'), backend: noConnection),
  Screen('home: nothing yet', at('/home'), backend: nothingYet),
  Screen('home: under review', at('/home'), backend: waitingForReview),
  Screen('card', at('/card')),
  Screen(
    'card: expired',
    at('/card'),
    backend: () =>
        withCard(profileJson(expiryDate: '2026-06-30', expired: true)),
  ),
  Screen(
    'card: PWD, no expiry',
    at('/card'),
    backend: () => withCard(profileJson(cardType: 'pwd')),
  ),
  Screen(
    'card: inactive',
    at('/card'),
    backend: () => withCard(profileJson(status: 'inactive')),
  ),
  Screen('card: no connection', at('/card'), backend: noConnection),
  Screen('QR code, full screen', at('/qr')),
  Screen('QR code: no connection', at('/qr'), backend: noConnection),
  Screen('history', at('/history')),
  Screen('history: filters', (tester, c, l10n) async {
    await at('/history')(tester, c, l10n);
    await tapOn(tester, find.byIcon(Icons.tune));
  }),
  Screen('history: no connection', at('/history'), backend: noConnection),
  Screen('history: nothing yet', at('/history'), backend: nothingYet),
  Screen('history: under review', at('/history'), backend: waitingForReview),
  Screen('details', at('/history/details', transaction)),
  Screen('details: under review', at('/history/details', underReview)),
  Screen('details: no amounts yet', at('/history/details', unconfirmed)),
  Screen('digital receipt', at('/history/details/receipt', transaction)),
  Screen(
    'digital receipt: no amounts yet',
    at('/history/details/receipt', unconfirmed),
  ),
  Screen('profile', at('/profile')),
  Screen('profile: no connection', at('/profile'), backend: noConnection),
  Screen('settings', at('/profile/settings')),
  Screen('log out dialog', (tester, c, l10n) async {
    await at('/profile/settings')(tester, c, l10n);
    await tapOn(tester, find.byIcon(Icons.logout));
  }),
  Screen('help', at('/profile/settings/help')),
  Screen('about', at('/profile/settings/about')),
  Screen('privacy notice', at('/privacy')),
  Screen('announcements', at('/home/announcements')),
  Screen(
    'announcements: no connection',
    at('/home/announcements'),
    backend: noConnection,
  ),
  Screen('announcements: none', at('/home/announcements'), backend: nothingYet),
  Screen(
    'announcement',
    at(
      '/home/announcements/details',
      Announcement.fromJson(announcementJson()),
    ),
  ),
  Screen('stores', at('/home/stores')),
  Screen('stores: no connection', at('/home/stores'), backend: noConnection),
  Screen('stores: none', at('/home/stores'), backend: nothingYet),
];

Future<void> openScreen(
  WidgetTester tester,
  Screen screen,
  AppLanguage language, {
  required bool largest,
}) async {
  final container = await pumpApp(
    tester,
    backend: screen.backend?.call(),
    settings: AppSettings(
      language: language,
      textSize: largest ? TextSizeOption.largest : TextSizeOption.standard,
    ),
    systemTextScale: largest ? 2.0 : 1.0,
    signedIn: screen.signedIn,
    appFonts: true,
  );
  await screen.open(tester, container, lookupAppLocalizations(language.locale));
}

void main() {
  tearDown(() => Intl.defaultLocale = null);

  for (final largest in [false, true]) {
    for (final language in AppLanguage.values) {
      group('${largest ? 'Largest' : 'Normal'} text, ${language.name}', () {
        for (final screen in screens) {
          testWidgets(screen.name, (tester) async {
            await openScreen(tester, screen, language, largest: largest);
            final broken = <String>{};
            void check() => broken.addAll(brokenTexts(tester));
            await scrollToTop(tester);
            await scrollToEnd(tester, step: 300, onStep: check);
            // Cards far down start to load once they are on screen.
            await settle(tester);
            await scrollToEnd(tester, step: 300, onStep: check);
            expect(tester.takeException(), isNull, reason: 'overflow');
            expect(broken, isEmpty);
          });
        }
      });
    }
  }

  for (final language in AppLanguage.values) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('tab names: one size, side by side, none cut off '
          '(${language.name}, text x$textScale)', (tester) async {
        await pumpApp(
          tester,
          settings: AppSettings(language: language),
          systemTextScale: textScale,
          appFonts: true,
        );
        final names = find.descendant(
          of: find.byType(AlalayBottomNav),
          matching: find.byWidgetPredicate((w) => w is Text),
        );
        expect(names, findsNWidgets(4));
        final sizes = {
          for (final name in tester.widgetList<Text>(names))
            name.textScaler!.scale(name.style!.fontSize!),
        };
        expect(sizes, hasLength(1));
        expect(sizes.single, greaterThanOrEqualTo(14));
        var end = 0.0;
        for (var i = 0; i < 4; i++) {
          final rect = tester.getRect(names.at(i));
          expect(rect.left, greaterThanOrEqualTo(end));
          end = rect.right;
        }
        expect(end, lessThanOrEqualTo(360));
        expect(brokenTexts(tester), isEmpty);
      });
    }
  }

  group('Tap targets at least 48 x 48, with labels', () {
    for (final screen in screens) {
      testWidgets(screen.name, (tester) async {
        final handle = tester.ensureSemantics();
        await openScreen(tester, screen, AppLanguage.english, largest: false);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  });
}

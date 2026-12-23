import 'dart:async';

import 'package:alalay_beneficiary/core/widgets/alalay_bottom_nav.dart';
import 'package:alalay_beneficiary/features/announcements/domain/announcement.dart';
import 'package:alalay_beneficiary/features/auth/data/qr_scanner_service.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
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
  const Screen(
    this.name,
    this.open, {
    this.signedIn = true,
    this.backend,
    this.session,
    this.signedOut,
    this.camera,
  });

  final String name;
  final OpenScreen open;
  final bool signedIn;
  final FakeBackend Function()? backend;
  final AuthSession? session;
  final SignedOutReason? signedOut;

  /// Why the camera cannot start.
  final CameraFailure? camera;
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

/// One path that answers with an error.
FakeBackend Function() refusing(
  String path,
  int status,
  String code, [
  Map<String, dynamic>? details,
]) =>
    () => FakeBackend()..routes[path] = (_) => errorBody(status, code, details);

/// The card check never answers.
FakeBackend checkingForever() =>
    FakeBackend()
      ..routes['/auth/activation/check'] = (_) =>
          Completer<ResponseBody>().future;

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

/// Activation up to the message about a scanned card.
OpenScreen scanned([String text = sampleCard]) =>
    (tester, c, l10n) => scanCard(tester, c, text);

/// Activation up to the PIN page, after "Activate my account" with [pin] and
/// [again].
OpenScreen newPin(String pin, String again) => (tester, c, l10n) async {
  await scanCard(tester, c);
  await acceptConsent(tester);
  await typePin(tester, pin, again);
  await tapOn(tester, find.text(l10n.activateButton));
};

Future<void> enterPin(
  WidgetTester tester,
  ProviderContainer c,
  AppLocalizations l10n,
) async {
  await typePin(tester, samplePin);
  await tapOn(tester, find.text(l10n.unlockButton));
}

final screens = <Screen>[
  Screen('start', signedIn: false, at('/start')),
  for (final reason in SignedOutReason.values)
    Screen(
      'start: signed out, ${reason.name}',
      signedIn: false,
      signedOut: reason,
      at('/start'),
    ),
  Screen('scan', signedIn: false, at('/activate')),
  Screen(
    'scan: checking the card',
    signedIn: false,
    backend: checkingForever,
    scanned(),
  ),
  Screen('scan: not a card', signedIn: false, scanned('https://example.com')),
  Screen(
    'scan: card not registered',
    signedIn: false,
    backend: refusing('/auth/activation/check', 422, 'CARD_NOT_REGISTERED'),
    scanned(),
  ),
  Screen(
    'scan: card revoked',
    signedIn: false,
    backend: refusing('/auth/activation/check', 422, 'CARD_REVOKED'),
    scanned('PWD-DEMO-2210-5566'),
  ),
  Screen(
    'scan: account deactivated',
    signedIn: false,
    backend: refusing('/auth/activation/check', 403, 'ACCOUNT_DEACTIVATED'),
    scanned(),
  ),
  Screen(
    'scan: no connection',
    signedIn: false,
    backend: noConnection,
    scanned(),
  ),
  for (final failure in CameraFailure.values)
    Screen(
      'scan: camera, ${failure.name}',
      signedIn: false,
      camera: failure,
      at('/activate'),
    ),
  Screen('consent', signedIn: false, scanned()),
  Screen('consent: not accepted', signedIn: false, (tester, c, l10n) async {
    await scanCard(tester, c);
    await tapOn(tester, find.text(l10n.continueButton));
  }),
  Screen('new PIN: too short', signedIn: false, newPin('12', '')),
  Screen('new PIN: not the same', signedIn: false, newPin(samplePin, '1')),
  Screen(
    'new PIN: card inactive',
    signedIn: false,
    backend: refusing('/auth/activation', 422, 'CARD_INACTIVE'),
    newPin(samplePin, samplePin),
  ),
  Screen('PIN', session: pinDueSession, at('/unlock')),
  Screen(
    'PIN: wrong',
    session: pinDueSession,
    backend: refusing('/beneficiary/pin', 401, 'PIN_INVALID', {
      'attemptsRemaining': 4,
    }),
    enterPin,
  ),
  Screen(
    'PIN: locked',
    session: pinDueSession,
    backend: refusing('/beneficiary/pin', 423, 'PIN_LOCKED', {
      'retryAfterSeconds': 900,
    }),
    enterPin,
  ),
  Screen(
    'PIN: no connection',
    session: pinDueSession,
    backend: noConnection,
    enterPin,
  ),
  Screen('PIN: forgotten', session: pinDueSession, (tester, c, l10n) async {
    await tapOn(tester, find.text(l10n.unlockForgot));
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
  Screen(
    'card: revoked',
    at('/card'),
    backend: () => withCard(profileJson(status: 'revoked')),
  ),
  Screen('card: no connection', at('/card'), backend: noConnection),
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
    session: screen.session,
    signedOut: screen.signedOut,
    scanner: FakeScanner(failure: screen.camera),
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

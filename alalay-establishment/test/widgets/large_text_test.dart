import 'package:capstone_alalay/core/widgets/alalay_bottom_nav.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/settings/domain/app_settings.dart';
import 'package:capstone_alalay/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';
import '../helpers/broken_texts.dart';
import '../helpers/samples.dart';
import '../helpers/test_app.dart';

// Checks on every main screen, in English and Filipino, on a 360 dp phone:
// - at normal and at the largest text size the app allows (2.0), nothing
//   overflows, no word is broken between two lines and no text is cut off;
// - no text is smaller than 14;
// - at normal size, every tap target is at least 48 x 48 and has a label.
//
// The app's own fonts are loaded so text is as wide as on a phone. For a
// harsher run, `--dart-define=WIDE_TEST_FONT=true` keeps the test font,
// which draws every letter 1 em wide (like a much longer translation).

const wideTestFont = bool.fromEnvironment('WIDE_TEST_FONT');

/// Fails when a text on screen is styled below 14. Icons are not text.
void expectTextAtLeast14(WidgetTester tester, String screen) {
  final small = <String>[];
  for (final widget in tester.widgetList<RichText>(find.byType(RichText))) {
    void visit(InlineSpan span, TextStyle? inherited) {
      final style = inherited == null
          ? span.style
          : inherited.merge(span.style);
      if (span is! TextSpan) return;
      final text = span.text ?? '';
      final family = style?.fontFamily ?? '';
      final isIcon =
          family.contains('MaterialIcons') || family.contains('CupertinoIcons');
      final size = style?.fontSize;
      if (text.trim().isNotEmpty && !isIcon && size != null && size < 14) {
        small.add('"$text" ($size)');
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit(widget.text, null);
  }
  expect(small, isEmpty, reason: '$screen: text below 14');
}

/// Fails when the page's scrolling area is squeezed by fixed parts (header,
/// title, bottom buttons) so that little of the content shows at once.
void expectRoomToScroll(WidgetTester tester, String screen) {
  for (final element in find.byType(Scrollable).evaluate()) {
    final state = (element as StatefulElement).state as ScrollableState;
    if (state.position.axis != Axis.vertical) continue;
    final box = element.renderObject! as RenderBox;
    // Only the page's own list: as wide as the phone.
    if (box.size.width < 360) continue;
    expect(
      box.size.height,
      greaterThanOrEqualTo(200),
      reason: '$screen: the scrolling area is only ${box.size.height} high',
    );
  }
}

/// Walks the whole screen: text sizes and whole words on each part, then no
/// overflow.
Future<void> checkScreen(WidgetTester tester, String screen) async {
  expectRoomToScroll(tester, screen);
  final broken = <String>{};
  await scrollToTop(tester);
  await scrollToEnd(
    tester,
    step: 300,
    onStep: () {
      expectTextAtLeast14(tester, screen);
      if (!wideTestFont) broken.addAll(brokenTexts(tester));
    },
  );
  expect(tester.takeException(), isNull, reason: '$screen: overflow');
  expect(broken, isEmpty, reason: '$screen: broken text');
  await scrollToTop(tester);
}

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
    this.cashier = cashierAna,
    this.ocr = const [],
    this.saveFlags = const [],
    this.unreachable = const [],
    this.history,
  });

  final String name;
  final OpenScreen open;
  final bool signedIn;
  final Map<String, String>? cashier;
  final List<ReceiptOcrOutcome> ocr;
  final List<String> saveFlags;

  /// Requests (`METHOD /path`) that never get an answer.
  final List<String> unreachable;

  /// The store's transactions; [sampleHistory] when null.
  final List<Map<String, dynamic>>? history;
}

Future<void> go(
  WidgetTester tester,
  ProviderContainer c,
  String location,
) async {
  routerOf(c).go(location);
  await settle(tester);
}

Future<void> typeAndVerify(
  WidgetTester tester,
  ProviderContainer c,
  AppLocalizations l10n,
  String id,
) async {
  await go(tester, c, '/verify');
  await tapOn(tester, find.text(l10n.verifyTabType));
  await tester.enterText(find.byType(TextFormField), id);
  await tester.pump();
  await tapOn(tester, find.text(l10n.verifyIdButton));
}

Future<void> toPreview(
  WidgetTester tester,
  ProviderContainer c,
  AppLocalizations l10n,
) async {
  await typeAndVerify(tester, c, l10n, validScId);
  await tapOn(tester, find.text(l10n.resultContinue));
  await tapOn(tester, find.text(l10n.captureTakePhoto));
}

Future<void> toCheck(
  WidgetTester tester,
  ProviderContainer c,
  AppLocalizations l10n,
) async {
  await toPreview(tester, c, l10n);
  await tapOn(tester, find.text(l10n.previewRead));
}

final screens = <Screen>[
  Screen('sign in', signedIn: false, (tester, c, l10n) async {
    await tapOn(tester, find.text(l10n.signInButton));
    expectInView(tester, find.text(l10n.usernameRequired));
  }),
  Screen('who is on duty', cashier: null, (tester, c, l10n) async {
    await tapOn(tester, find.text(l10n.dutyProceed));
  }),
  Screen(
    'who is on duty: no connection',
    cashier: null,
    unreachable: ['GET /establishments/$estId/cashiers'],
    (tester, c, l10n) async {
      expect(find.text(l10n.errorOfflineTitle), findsOneWidget);
    },
  ),
  Screen('home', (tester, c, l10n) async {}),
  Screen('home: nothing yet', history: [], (tester, c, l10n) async {}),
  Screen('home: no connection', unreachable: ['GET /transactions'], (
    tester,
    c,
    l10n,
  ) async {
    await scrollTo(tester, find.text(l10n.tryAgain));
  }),
  Screen('verify: scan', (tester, c, l10n) => go(tester, c, '/verify')),
  Screen('verify: type, wrong format', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, 'SC-1');
  }),
  Screen('result: valid', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, validScId);
  }),
  Screen(
    'result: unconfirmed save, still offline',
    ocr: [pharmacyReceipt],
    unreachable: ['POST /transactions'],
    (tester, c, l10n) async {
      await toCheck(tester, c, l10n);
      await tapOn(tester, find.text(l10n.checkSave));
      // The Verify page is still scrolled from the first card check.
      await go(tester, c, '/verify');
      await scrollToTop(tester);
      await typeAndVerify(tester, c, l10n, validScId);
      await tapOn(tester, find.text(l10n.unconfirmedFinish));
      // The page moved to the message.
      expectInView(tester, find.text(l10n.saveFailedTitle));
      expectInView(tester, find.text(l10n.unconfirmedOffline), long: true);
    },
  ),
  Screen('result: expired', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, expiredId);
  }),
  Screen('result: inactive', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, inactiveId);
  }),
  Screen('result: not found', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, unknownId);
  }),
  Screen(
    'result: no connection',
    unreachable: ['GET /cards/verify/$validScId'],
    (tester, c, l10n) async {
      await typeAndVerify(tester, c, l10n, validScId);
      expect(find.text(l10n.resultNetworkTitle), findsOneWidget);
    },
  ),
  Screen('receipt photo', (tester, c, l10n) async {
    await typeAndVerify(tester, c, l10n, validScId);
    await tapOn(tester, find.text(l10n.resultContinue));
  }),
  Screen(
    'preview: still not clear',
    ocr: [unclear(UnclearReason.tooDark), unclear(UnclearReason.valuesMissing)],
    (tester, c, l10n) async {
      await toCheck(tester, c, l10n);
      await tapOn(tester, find.text(l10n.retakePhoto));
      await tapOn(tester, find.text(l10n.previewRead));
      expectInView(tester, find.text(l10n.unclearAgainTitle));
    },
  ),
  Screen(
    'check: typed, with errors',
    ocr: [unclear(UnclearReason.tooDark), unclear(UnclearReason.valuesMissing)],
    (tester, c, l10n) async {
      await toCheck(tester, c, l10n);
      await tapOn(tester, find.text(l10n.retakePhoto));
      await tapOn(tester, find.text(l10n.previewRead));
      await tapOn(tester, find.text(l10n.typeValues));
      await tapOn(tester, find.text(l10n.checkSave));
      expectInView(tester, find.text(l10n.ruleTotalMissing));
    },
  ),
  Screen(
    'check: not saved, no connection',
    ocr: [pharmacyReceipt],
    unreachable: ['POST /transactions'],
    (tester, c, l10n) async {
      await toCheck(tester, c, l10n);
      await tapOn(tester, find.text(l10n.checkSave));
      expectInView(tester, find.text(l10n.saveFailedTitle));
      expectInView(tester, find.text(l10n.saveOfflineBody), long: true);
      expect(fieldText(tester, 0), '470.00');
      expect(fieldText(tester, 1), '83.93');
    },
  ),
  Screen('check: mixed receipt', ocr: [mixedReceipt], toCheck),
  Screen(
    'saved: needs review and flags',
    ocr: [mixedReceipt],
    saveFlags: ['overBnpcWeeklyCap', 'unusualFrequency'],
    (tester, c, l10n) async {
      await toCheck(tester, c, l10n);
      await tapOn(tester, find.text(l10n.checkSave));
    },
  ),
  Screen('transactions: receipts', (tester, c, l10n) async {
    await go(tester, c, '/transactions');
  }),
  Screen('transactions: discount history', (tester, c, l10n) async {
    await go(tester, c, '/transactions');
    await tapOn(tester, find.text(l10n.historyTabDiscounts));
  }),
  Screen('transactions: nothing yet', history: [], (tester, c, l10n) async {
    await go(tester, c, '/transactions');
  }),
  Screen('transactions: no connection', unreachable: ['GET /transactions'], (
    tester,
    c,
    l10n,
  ) async {
    await go(tester, c, '/transactions');
    expect(find.text(l10n.errorOfflineTitle), findsOneWidget);
  }),
  Screen('transaction details', (tester, c, l10n) async {
    await go(tester, c, '/transactions/ALY-26-0000012');
  }),
  Screen(
    'transaction details: no connection',
    unreachable: ['GET /transactions', 'GET /transactions/ALY-26-0000012'],
    (tester, c, l10n) async {
      await go(tester, c, '/transactions/ALY-26-0000012');
      expect(find.text(l10n.errorOfflineTitle), findsOneWidget);
    },
  ),
  Screen('digital receipt', (tester, c, l10n) async {
    await go(tester, c, '/transactions/ALY-26-0000011/receipt');
  }),
  Screen('settings', (tester, c, l10n) => go(tester, c, '/settings')),
  Screen('log out dialog', (tester, c, l10n) async {
    await go(tester, c, '/settings');
    await tapOn(tester, find.text(l10n.logoutButton).last);
  }),
  Screen('store PIN, wrong', (tester, c, l10n) async {
    await go(tester, c, '/settings');
    await tapOn(tester, find.text(l10n.cashierListTitle));
    await tester.enterText(find.byType(TextField).last, '0000');
    await tapOn(tester, find.text(l10n.confirm));
  }),
  Screen('cashier list', (tester, c, l10n) async {
    await go(tester, c, '/settings');
    await tapOn(tester, find.text(l10n.cashierListTitle));
    await tester.enterText(find.byType(TextField).last, '1234');
    await tapOn(tester, find.text(l10n.confirm));
  }),
];

Future<(ProviderContainer, AppLocalizations)> openScreen(
  WidgetTester tester,
  Screen screen,
  AppLanguage language, {
  required double textScale,
}) async {
  final backend = FakeBackend()
    ..transactions = screen.history ?? sampleHistory()
    ..saveFlags = screen.saveFlags;
  for (final request in screen.unreachable) {
    backend.routes[request] = offline;
  }
  final container = await pumpApp(
    tester,
    backend: backend,
    ocr: FakeOcr([...screen.ocr]),
    settings: AppSettings(language: language),
    textScale: textScale,
    signedIn: screen.signedIn,
    cashier: screen.cashier,
    appFonts: !wideTestFont,
  );
  final l10n = lookupAppLocalizations(language.locale);
  await screen.open(tester, container, l10n);
  return (container, l10n);
}

void main() {
  for (final (size, textScale) in [('Normal', 1.0), ('Largest', 2.0)]) {
    for (final language in AppLanguage.values) {
      group('$size text, 360 dp, ${language.name}', () {
        for (final screen in screens) {
          testWidgets(screen.name, (tester) async {
            await openScreen(tester, screen, language, textScale: textScale);
            await checkScreen(tester, '${screen.name} (${language.name})');
          });
        }
      });
    }
  }

  for (final textScale in [1.0, 2.0]) {
    for (final language in AppLanguage.values) {
      testWidgets(
        'tab names: one size, side by side, none cut off '
        '(${language.name}, text x$textScale)',
        skip: wideTestFont,
        (tester) async {
          await pumpApp(
            tester,
            settings: AppSettings(language: language),
            textScale: textScale,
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
        },
      );
    }
  }

  group('Tap targets at least 48 x 48, with labels', () {
    for (final screen in screens) {
      testWidgets(screen.name, (tester) async {
        final handle = tester.ensureSemantics();
        await openScreen(tester, screen, AppLanguage.english, textScale: 1.0);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  });
}

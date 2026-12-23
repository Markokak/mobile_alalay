import 'dart:async';
import 'dart:math' as math;

import 'package:alalay_beneficiary/app.dart';
import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/core/network/auth_interceptor.dart';
import 'package:alalay_beneficiary/core/router/app_router.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/auth/data/qr_scanner_service.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/settings/data/settings_repository.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

/// Answers each API path with sample JSON from fixtures.dart. Tests change
/// [routes] to send other answers: JSON (sent as 200), a [ResponseBody], a
/// future of one, or [offline] for no connection. Test-only.
class FakeBackend {
  FakeBackend() {
    adapter = FakeAdapter(_handle);
  }

  late final FakeAdapter adapter;

  final Map<String, Object Function(RequestOptions)> routes = {
    '/auth/activation/check': (_) => noContent(),
    '/auth/activation': (_) => jsonBody(201, activationJson()),
    '/beneficiary/pin': (_) => noContent(),
    '/beneficiary/profile': (_) => {
      'role': 'cardholder',
      'cardholder': profileJson(expiryDate: '2030-12-31'),
    },
    '/beneficiary/bnpc-usage': (_) => bnpcWeekJson(),
    '/beneficiary/savings-summary': (_) => savingsSummaryJson(),
    '/beneficiary/transactions': (_) => pageJson([
      transactionJson(),
      transactionJson(
        id: '665f1c2b9a1e4b0012345690',
        reference: 'ALY-26-0000043',
        storeName: 'Grocery Demo With A Fairly Long Store Name',
        branch: 'Batasan Hills Branch',
        businessType: 'grocery',
        discountCentavos: 5000,
        discountType: 'five',
        receiptStatus: 'needsReview',
      ),
    ]),
    '/announcements': (_) => pageJson([announcementJson()]),
    '/beneficiary/establishments': (_) => pageJson([
      establishmentJson(),
      establishmentJson(
        name: 'Restaurant Demo',
        branch: 'Fairview',
        businessType: 'restaurant',
      ),
    ]),
  };

  FutureOr<ResponseBody> _handle(RequestOptions options) {
    final route = routes[options.path];
    if (route == null) {
      return jsonBody(404, {
        'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
      });
    }
    return switch (route(options)) {
      final ResponseBody answer => answer,
      final Future<ResponseBody> answer => answer,
      final json => jsonBody(200, json),
    };
  }

  List<RequestOptions> requestsTo(String path) => [
    for (final r in adapter.requests)
      if (r.path == path) r,
  ];

  /// The paths asked for so far, in order.
  List<String> get paths => [for (final r in adapter.requests) r.path];

  /// Signs out and asks for the PIN like the real client, but without
  /// timeouts and retries, so no timers outlive a test.
  ApiClient client(
    LocalStorageService storage,
    void Function(ApiException) onAuthError,
  ) => ApiClient(
    Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(storage: storage, onAuthError: onAuthError),
      ),
  );
}

/// A scanner without a camera; [scan] plays the text of a QR code. Like the
/// real one, it reads nothing while it is stopped. Test-only.
class FakeScanner implements QrScannerService {
  FakeScanner({this.failure});

  /// Why the camera cannot start, or null when it can.
  CameraFailure? failure;
  bool running = false;
  int starts = 0;

  final _detections = StreamController<String>.broadcast();

  void scan(String text) {
    if (running) _detections.add(text);
  }

  @override
  Stream<String> get detections => _detections.stream;

  @override
  Widget buildPreview() => const SizedBox.expand();

  @override
  Future<CameraFailure?> start() async {
    if (running) return null;
    starts++;
    running = failure == null;
    return failure;
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> dispose() async => running = false;
}

/// The scanner of the app under test.
FakeScanner scannerOf(ProviderContainer container) =>
    container.read(qrScannerFactoryProvider)() as FakeScanner;

/// A sample card number, as in the QR code of a printed mock card.
const sampleCard = 'SC-DEMO-0187-2041';
const samplePin = '482915';

/// Signed in, but the PIN must be entered first.
final pinDueSession = AuthSession(pinDueAt: DateTime.utc(2026));

/// Activation up to the consent page: opens the scanner and scans [text].
Future<void> scanCard(
  WidgetTester tester,
  ProviderContainer container, [
  String text = sampleCard,
]) async {
  if (locationOf(container) != '/activate') {
    unawaited(routerOf(container).push('/activate'));
    await settle(tester);
  }
  scannerOf(container).scan(text);
  await settle(tester);
}

/// Activation up to the PIN page.
Future<void> acceptConsent(WidgetTester tester) async {
  await tapOn(tester, find.byType(Checkbox));
  await tapOn(tester, find.byType(FilledButton));
}

/// Types [pin] in the first box, and [again] in the second if there is one.
Future<void> typePin(WidgetTester tester, String pin, [String? again]) async {
  await tester.enterText(find.byType(TextField).first, pin);
  if (again != null) {
    await tester.enterText(find.byType(TextField).last, again);
  }
  await settle(tester, frames: 3);
}

var _fontsLoaded = false;

/// The fonts bundled with the app, so text in tests is as wide as on a
/// phone (the default test font draws every letter as a 1 em square).
Future<void> _loadAppFonts(WidgetTester tester) async {
  if (_fontsLoaded) return;
  await tester.runAsync(() async {
    final loader = FontLoader('Montserrat');
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
    ]) {
      loader.addFont(
        rootBundle.load('assets/fonts/montserrat/Montserrat-$weight.ttf'),
      );
    }
    await loader.load();
  });
  _fontsLoaded = true;
}

/// Starts the real app (router, theme, languages) on a phone-sized screen.
///
/// [systemTextScale] is the phone's own text size; the app multiplies it by
/// the text size in [settings] and caps the result at
/// `AppConfig.maxTextScale`. [appFonts] draws text with the app's own font,
/// also in the tests after it. [session] says when the signed-in cardholder
/// must enter the PIN again; [signedOut] is why a phone was signed out.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeBackend? backend,
  AppSettings settings = const AppSettings(),
  double systemTextScale = 1.0,
  Size size = const Size(360, 780),
  bool signedIn = true,
  bool demoMode = false,
  bool useDemoApi = false,
  AuthSession? session,
  SignedOutReason? signedOut,
  FakeScanner? scanner,
  bool appFonts = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final storage = LocalStorageService(
    await SharedPreferences.getInstance(),
    const FlutterSecureStorage(),
  );
  if (signedIn) await storage.writeSessionToken('header.payload.signature');
  if (signedOut != null) {
    await storage.setString('auth.signedOut', signedOut.name);
  }
  final api = backend ?? FakeBackend();
  final camera = scanner ?? FakeScanner();

  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = systemTextScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  if (appFonts) await _loadAppFonts(tester);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      localStorageProvider.overrideWithValue(storage),
      demoModeProvider.overrideWithValue(demoMode),
      if (!useDemoApi)
        apiClientProvider.overrideWith(
          (ref) => api.client(
            storage,
            (e) => ref.read(authSessionProvider.notifier).handleAuthError(e),
          ),
        ),
      qrScannerFactoryProvider.overrideWithValue(() => camera),
      initialSessionProvider.overrideWithValue(
        signedIn ? session ?? AuthSession(pinDueAt: DateTime.utc(2099)) : null,
      ),
      initialSettingsProvider.overrideWithValue(settings),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const AlalayBeneficiaryApp(),
    ),
  );
  await settle(tester);
  return container;
}

/// Lets requests answer and screens rebuild. Spinners never settle, so this
/// pumps a fixed number of frames instead of `pumpAndSettle`.
Future<void> settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

GoRouter routerOf(ProviderContainer container) =>
    container.read(routerProvider);

/// The location on top, pushed pages included.
String locationOf(ProviderContainer container) =>
    routerOf(container).state.uri.toString();

/// Taps the widget found by [finder] after scrolling it into view.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pump();
  await tester.tap(finder.first);
  await settle(tester);
}

/// Scrolls the page's vertical list down until [finder] is on screen.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  final vertical = find.byWidgetPredicate(
    (w) =>
        w is Scrollable &&
        axisDirectionToAxis(w.axisDirection) == Axis.vertical,
  );
  await tester.scrollUntilVisible(finder, 200, scrollable: vertical.first);
  await tester.pump();
}

/// Fails unless [finder] can be read without scrolling: inside the part of
/// the page that shows now, not under the header, the phone's status bar or
/// past the end. A [long] text (largest size) only has to start there.
void expectInView(WidgetTester tester, Finder finder, {bool long = false}) {
  final page = tester.getRect(
    find.ancestor(of: finder, matching: find.byType(Scrollable)).first,
  );
  final statusBar = tester.view.padding.top / tester.view.devicePixelRatio;
  final top = math.max(page.top, statusBar);
  final text = tester.getRect(finder);
  final end = long ? text.top + math.min(text.height, 96) : text.bottom;
  expect(
    text.top >= top - 0.5 && end <= page.bottom + 0.5,
    isTrue,
    reason:
        '${finder.describeMatch(Plurality.one)} is at $text; '
        'the page shows $page',
  );
}

/// Scrolls every vertical list on screen to its end, a little at a time, so
/// each part of a long screen is built and laid out once. [onStep] runs on
/// each part, the first and the last included. Returns how many steps it
/// took.
Future<int> scrollToEnd(
  WidgetTester tester, {
  double step = 400,
  void Function()? onStep,
}) async {
  var steps = 0;
  for (var round = 0; round < 60; round++) {
    onStep?.call();
    var moved = false;
    for (final element in find.byType(Scrollable).evaluate()) {
      final state = (element as StatefulElement).state as ScrollableState;
      final position = state.position;
      if (position.axis != Axis.vertical || !position.hasContentDimensions) {
        continue;
      }
      if (position.pixels < position.maxScrollExtent) {
        position.jumpTo(
          math.min(position.pixels + step, position.maxScrollExtent),
        );
        moved = true;
      }
    }
    if (!moved) break;
    steps++;
    await tester.pump();
  }
  return steps;
}

/// Scrolls every vertical list on screen back to the top.
Future<void> scrollToTop(WidgetTester tester) async {
  for (final element in find.byType(Scrollable).evaluate()) {
    final position =
        ((element as StatefulElement).state as ScrollableState).position;
    if (position.axis == Axis.vertical && position.hasContentDimensions) {
      position.jumpTo(position.minScrollExtent);
    }
  }
  await tester.pump();
}

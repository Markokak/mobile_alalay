import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:capstone_alalay/app.dart';
import 'package:capstone_alalay/core/network/api_client.dart';
import 'package:capstone_alalay/core/router/app_router.dart';
import 'package:capstone_alalay/core/storage/local_storage_service.dart';
import 'package:capstone_alalay/core/utils/clock.dart';
import 'package:capstone_alalay/core/utils/id_masker.dart';
import 'package:capstone_alalay/features/auth/data/auth_repository.dart';
import 'package:capstone_alalay/features/auth/domain/auth_session.dart';
import 'package:capstone_alalay/features/receipt/data/image_quality_checker.dart';
import 'package:capstone_alalay/features/receipt/data/item_category_resolver.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_camera.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/settings/data/settings_repository.dart';
import 'package:capstone_alalay/features/settings/domain/app_settings.dart';
import 'package:capstone_alalay/features/transactions/data/transaction_repository.dart';
import 'package:capstone_alalay/features/verify/data/qr_scanner_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

/// A test stand-in for the ALALAY API: the sample registry and the store's
/// transactions, answering like the real endpoints.
/// [routes] replaces the answer for `METHOD /path`; a route that returns
/// null falls through to the normal answer. Test-only.
class FakeBackend {
  FakeBackend() {
    adapter = FakeAdapter(_handle);
  }

  late final FakeAdapter adapter;

  /// What `GET /transactions` returns (newest first).
  List<Map<String, dynamic>> transactions = [];

  /// `createdAt` of the next saved transactions.
  String saveTime = '2026-12-22T04:00:00.000Z';

  final Map<String, Object? Function(RequestOptions)> routes = {};
  final Map<String, Map<String, dynamic>> _byRequestId = {};
  int _nextReference = 100;

  List<RequestOptions> get requests => adapter.requests;

  List<RequestOptions> requestsTo(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  ResponseBody _handle(RequestOptions o) {
    final answer = routes['${o.method} ${o.path}']?.call(o);
    if (answer != null) {
      return answer is ResponseBody ? answer : jsonBody(200, answer);
    }
    final path = o.path;
    switch (o.method) {
      case 'POST' when path == '/auth/login':
        return jsonBody(200, loginJson());
      case 'GET' when path.startsWith('/cards/verify/'):
        final id = Uri.decodeComponent(path.substring('/cards/verify/'.length));
        return jsonBody(200, verifyJson(id));
      case 'GET' when path == '/transactions':
        return jsonBody(200, pageJson(transactions));
      case 'POST' when path == '/transactions':
        return saveTransaction(o);
      case 'GET' when path.startsWith('/transactions/'):
        final reference = Uri.decodeComponent(
          path.substring('/transactions/'.length),
        );
        final tx = transactions
            .where((t) => t['reference'] == reference)
            .firstOrNull;
        return tx == null
            ? jsonBody(404, errorJson('TRANSACTION_NOT_FOUND'))
            : jsonBody(200, {'transaction': tx});
    }
    return jsonBody(404, errorJson('NOT_FOUND'));
  }

  /// The JSON of a request: its body, or the `data` field next to a file.
  static Map<String, dynamic> bodyOf(RequestOptions o) => switch (o.data) {
    final FormData form => jsonDecode(
      form.fields.singleWhere((f) => f.key == 'data').value,
    ) as Map<String, dynamic>,
    final Map<dynamic, dynamic> json => Map<String, dynamic>.from(json),
    _ => <String, dynamic>{},
  };

  /// The receipt photos in a request.
  static List<MultipartFile> photosOf(RequestOptions o) => [
    if (o.data case final FormData form)
      for (final file in form.files)
        if (file.key == 'image') file.value,
  ];

  /// `POST /transactions` as the server does it: a repeated
  /// `clientRequestId` returns the record saved the first time, a new record
  /// needs its photo, and the server sets the receipt status from the
  /// reasons. Values nobody confirmed are not sent back.
  ResponseBody saveTransaction(RequestOptions o) {
    final body = bodyOf(o);
    const week = {
      'usedCentavos': 0,
      'capCentavos': 12500,
      'remainingCentavos': 12500,
    };
    final requestId = body['clientRequestId'] as String?;
    final earlier = requestId == null ? null : _byRequestId[requestId];
    if (earlier != null) {
      return jsonBody(
        200,
        {'transaction': earlier, 'bnpcWeek': week},
        headers: {
          'idempotent-replayed': ['true'],
        },
      );
    }
    if (photosOf(o).isEmpty) return jsonBody(400, errorJson('IMAGE_REQUIRED'));

    final idNumber = body['idNumber'] as String;
    final total = body['totalCentavos'] as int?;
    final discount = body['discountCentavos'] as int?;
    final type = body['discountType'] as String?;
    final reasons = {
      ...List<String>.from(body['reviewReasons'] as List),
      if (type == 'mixed') 'mixed',
    };
    final anyEmpty = total == null || discount == null || type == null;
    if (anyEmpty && reasons.isEmpty) {
      return jsonBody(400, errorJson('VALIDATION_ERROR'));
    }
    final hidden =
        reasons.contains('unclear') || reasons.contains('wrongValues');
    final reference = 'ALY-26-${(_nextReference++).toString().padLeft(7, '0')}';
    final tx = transactionJson(
      reference: reference,
      masked: IdMasker.mask(idNumber),
      cardType: idNumber.startsWith('PWD') ? 'pwd' : 'sc',
      createdAt: saveTime,
      totalCentavos: hidden ? null : total,
      discountCentavos: hidden ? null : discount,
      discountType: hidden ? null : type,
      itemCategories: hidden
          ? const []
          : List<String>.from(body['itemCategories'] as List),
      receiptStatus: reasons.isEmpty ? 'ok' : 'needsReview',
      reviewReasons: reasons.toList(),
      receiptNumber: body['receiptNumber'] as String?,
      receiptImageUrl: '/v1/transactions/$reference/receipt-image',
      cashierName: body['cashierName'] as String,
    );
    if (requestId != null) _byRequestId[requestId] = tx;
    transactions = [tx, ...transactions];
    return jsonBody(201, {'transaction': tx, 'bnpcWeek': week});
  }

  /// No timeouts and no retry interceptor, so no timers outlive a test.
  ApiClient get client => ApiClient(
    Dio(BaseOptions(baseUrl: 'http://api.test/v1'))
      ..httpClientAdapter = adapter,
  );
}

/// Hands out receipt photo paths in order. The default paths do not exist
/// on disk, so no file work runs inside widget tests; [samplePhoto] stands
/// in for what is in them.
class FakeCamera implements ReceiptCamera {
  FakeCamera([List<String>? photos]) : photos = photos ?? [];

  final List<String> photos;
  int taken = 0;

  /// Makes the next [takePhoto] fail.
  ReceiptCameraFailure? failNext;

  @override
  Future<String?> takePhoto() async {
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw ReceiptCameraException(failure);
    }
    taken++;
    return photos.isEmpty
        ? '/test-photos/receipt-$taken.jpg'
        : photos.removeAt(0);
  }

  @override
  Future<String?> recoverLostPhoto() async => null;
}

/// The start and end of a JPEG file.
final samplePhoto = Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 0xD9]);

/// Returns the queued outcomes in order instead of running ML Kit.
class FakeOcr extends ReceiptOcrService {
  FakeOcr([List<ReceiptOcrOutcome>? outcomes])
    : outcomes = outcomes ?? [],
      super(
        const ImageQualityChecker(),
        const BusinessTypeItemCategoryResolver(),
      );

  final List<ReceiptOcrOutcome> outcomes;
  final List<String> readPaths = [];

  @override
  Future<ReceiptOcrOutcome> process(
    String imagePath,
    Establishment establishment,
  ) async {
    readPaths.add(imagePath);
    return outcomes.removeAt(0);
  }
}

/// A scanner without a camera; [emit] plays a scanned QR payload.
class FakeScanner implements QrScannerService {
  final _detections = StreamController<String>.broadcast();

  void emit(String payload) => _detections.add(payload);

  @override
  Stream<String> get detections => _detections.stream;

  @override
  Widget buildPreview({
    required Widget Function(BuildContext context, QrScannerFailure failure)
    errorBuilder,
  }) => const SizedBox.expand();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> dispose() async {}
}

/// The fonts bundled with the app, so text in tests is as wide as on a
/// phone (the default test font draws every letter as a 1 em square).
const _appFonts = {
  'Lexend': [
    'assets/fonts/lexend/Lexend-Regular.ttf',
    'assets/fonts/lexend/Lexend-Medium.ttf',
    'assets/fonts/lexend/Lexend-SemiBold.ttf',
    'assets/fonts/lexend/Lexend-Bold.ttf',
    'assets/fonts/lexend/Lexend-ExtraBold.ttf',
  ],
  'Atkinson Hyperlegible': [
    'assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf',
    'assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf',
  ],
};
var _fontsLoaded = false;

Future<void> _loadAppFonts(WidgetTester tester) async {
  if (_fontsLoaded) return;
  await tester.runAsync(() async {
    for (final MapEntry(key: family, value: files) in _appFonts.entries) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load(file));
      }
      await loader.load();
    }
  });
  _fontsLoaded = true;
}

AuthSession sampleSession() => AuthSession(
  establishment: Establishment.fromJson(establishmentJson()),
  username: 'sample.store',
  provisional: false,
);

/// Noon in Manila on 22 Dec 2026 (04:00 UTC).
final sampleNow = DateTime.utc(2026, 12, 22, 4);

/// Starts the real app (router, theme, languages) on a phone-sized screen.
/// Signed in with [cashier] on duty unless told otherwise. [reopened] starts
/// it again with what the app before it left on the phone. [photoGone]: the
/// receipt photos are no longer on the phone.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeBackend? backend,
  FakeCamera? camera,
  FakeOcr? ocr,
  FakeScanner? scanner,
  AppSettings settings = const AppSettings(),
  double textScale = 1.0,
  Size size = const Size(360, 780),
  bool signedIn = true,
  bool demoMode = false,
  bool useDemoApi = false,
  String? cashier = cashierAna,
  DateTime? now,
  bool appFonts = true,
  bool reopened = false,
  bool photoGone = false,
}) async {
  if (reopened) {
    // Closes the first app: what it held in memory is gone.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  } else {
    SharedPreferences.setMockInitialValues({
      if (signedIn) 'cashier.name.$estId': ?cashier,
    });
    FlutterSecureStorage.setMockInitialValues({
      if (signedIn) 'auth.token': 'test-token',
    });
  }
  final prefs = await SharedPreferences.getInstance();
  if (reopened) await prefs.reload();
  final storage = LocalStorageService(prefs, const FlutterSecureStorage());

  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  if (appFonts) await _loadAppFonts(tester);
  final clock = now ?? sampleNow;
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      localStorageProvider.overrideWithValue(storage),
      demoModeProvider.overrideWithValue(demoMode),
      if (!useDemoApi)
        apiClientProvider.overrideWithValue((backend ?? FakeBackend()).client),
      initialSessionProvider.overrideWithValue(
        signedIn ? sampleSession() : null,
      ),
      initialSettingsProvider.overrideWithValue(settings),
      receiptCameraProvider.overrideWithValue(camera ?? FakeCamera()),
      receiptOcrServiceProvider.overrideWithValue(ocr ?? FakeOcr()),
      photoReaderProvider.overrideWithValue(
        (_) async => photoGone ? null : samplePhoto,
      ),
      qrScannerFactoryProvider.overrideWithValue(
        () => scanner ?? FakeScanner(),
      ),
      clockProvider.overrideWithValue(() => clock),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const AlalayApp()),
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

/// Scrolls every vertical list on screen to its end, a little at a time, so
/// each part of a long screen is built and laid out once. [onStep] runs on
/// each part, the first and the last included.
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

/// Opens the Verify tab.
Future<void> openVerify(
  WidgetTester tester,
  ProviderContainer container,
) async {
  routerOf(container).go('/verify');
  await settle(tester);
}

/// Types [id] on the "Enter ID number" tab and checks it.
Future<void> verifyTyped(
  WidgetTester tester,
  ProviderContainer container,
  String id,
) async {
  await openVerify(tester, container);
  await tapOn(tester, find.text('Enter ID number'));
  await tester.enterText(find.byType(TextFormField), id);
  await tester.pump();
  await tapOn(tester, find.text('Verify ID'));
}

/// Everything the app wrote to the phone, for "never stored" checks.
Future<String> storedOnPhone() async {
  final prefs = await SharedPreferences.getInstance();
  final secure = await const FlutterSecureStorage().readAll();
  return [
    for (final key in prefs.getKeys()) '$key=${prefs.get(key)}',
    for (final e in secure.entries) '${e.key}=${e.value}',
  ].join('\n');
}

/// The text in the [index]th text field on screen.
String fieldText(WidgetTester tester, int index) => tester
    .widget<EditableText>(find.byType(EditableText).at(index))
    .controller
    .text;

/// Every text on screen, joined, for "never shows" checks.
String allText(WidgetTester tester) => [
  for (final w in tester.widgetList<Text>(find.byType(Text)))
    w.data ?? w.textSpan?.toPlainText() ?? '',
  for (final w in tester.widgetList<RichText>(find.byType(RichText)))
    w.text.toPlainText(),
  for (final w in tester.widgetList<EditableText>(find.byType(EditableText)))
    w.controller.text,
].join('\n');

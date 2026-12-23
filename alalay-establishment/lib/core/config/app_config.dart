import 'package:flutter/foundation.dart';

/// Where the app takes item categories from. [OPEN]
enum ItemCategorySource {
  /// Keywords printed on the receipt. When none match, the store's business
  /// type gives the suggestion (Pharmacy: medicine, Grocery: BNPC).
  receiptKeywords,

  /// The store's business type only.
  establishmentBusinessType,
}

/// Turns a raw QR payload into an ID number, or returns null when the
/// payload holds no usable ID.
typedef QrPayloadParser = String? Function(String rawPayload);

/// Single source of truth for business rules, API environment settings and
/// open decisions. Pending laws or policy changes are applied here only.
///
/// Screen text lives in the language files (lib/l10n/*.arb), not here.
abstract final class AppConfig {
  // ---------------------------------------------------------------------------
  // API environment
  // ---------------------------------------------------------------------------

  /// Set per build: `--dart-define=API_BASE_URL=http://10.0.2.2:3000/v1`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.alalay-qc.local/v1',
  );

  /// Synthetic sign-in and API data; never enabled in release builds.
  static const bool demoMode =
      !kReleaseMode &&
      bool.fromEnvironment('ALALAY_DEMO_MODE', defaultValue: false);
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Saving a transaction sends its receipt photo (up to 5 MB) in the same
  /// request.
  static const Duration sendTimeout = Duration(seconds: 60);

  /// Retries for idempotent requests (GET) on timeouts and connection errors.
  /// Saving is never retried on its own: the cashier taps Save again, and the
  /// same `clientRequestId` keeps it from being saved twice.
  static const int maxRetries = 2;

  // The temporary login bypass lives on the server (`ALLOW_BYPASS_AUTH` in
  // alalay-backend/.env). The app always calls `POST /auth/login` and gets a
  // real token either way; the server reports `authMode: "bypass"` while it
  // is on, and refuses to start with it in production.

  // ---------------------------------------------------------------------------
  // Business time
  // ---------------------------------------------------------------------------

  /// Asia/Manila is UTC+8 with no daylight saving time. "Today" and every
  /// date on screen follow business time, whatever the phone's time zone.
  static const Duration businessTimeOffset = Duration(hours: 8);

  // The weekly BNPC (5%) total and its limit are worked out by the server for
  // the staff of the Web Portal. This app does not show them.

  // ---------------------------------------------------------------------------
  // Cardholder ID
  // ---------------------------------------------------------------------------

  /// ID number format, same as the backend `ID_NUMBER_PATTERN`. [OPEN O1]
  static const String idNumberPattern = r'^(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}$';
  static final RegExp idNumberRegExp = RegExp(idNumberPattern);

  /// Formats shown in the ID number error (same in every language).
  static const String idNumberExampleSc = 'SC-XXXX-0000-0000';
  static const String idNumberExamplePwd = 'PWD-XXXX-0000-0000';

  /// Extracts the ID number from a QR payload. [SUGGESTION]
  static const QrPayloadParser qrPayloadParser = defaultQrPayloadParser;

  /// Characters left visible when an ID number is masked.
  static const int maskVisibleDigits = 3;

  /// Show the cardholder's display name in results and history.
  static const bool showCardholderName = true;

  // ---------------------------------------------------------------------------
  // Receipt OCR
  // ---------------------------------------------------------------------------

  // Values read from the photo cannot be typed or changed in the app: the
  // cashier checks them and rescans the receipt when one is wrong.

  /// [OPEN]
  static const ItemCategorySource itemCategorySource =
      ItemCategorySource.receiptKeywords;

  /// Photos of one receipt that are read before it may be saved for review:
  /// the first photo and one rescan.
  static const int receiptPhotoAttempts = 2;

  /// Same receipt number at the same establishment. [SUGGESTION]
  /// Must match `ENABLE_DUPLICATE_RECEIPT_CHECK` on the server, which answers
  /// the save with 409 `DUPLICATE_RECEIPT`. When on, the app reads the
  /// receipt number and sends it.
  static const bool enableDuplicateReceiptCheck = false;

  /// Image quality gate applied before and after OCR.
  static const int minReceiptImageShortSide = 600;
  static const double minReceiptBrightness = 0.15;
  static const double maxReceiptBrightness = 0.95;
  static const int minReceiptTextLines = 5;

  /// Longest edge requested from the camera, in pixels.
  static const double receiptCaptureMaxEdge = 2400;

  // ---------------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------------

  // Same-day correction is not offered: the API has no endpoint to change a
  // recorded transaction.

  /// Days of history fetched and cached for offline viewing.
  static const int historyWindowDays = 90;

  // ---------------------------------------------------------------------------
  // Cashier on duty
  // ---------------------------------------------------------------------------

  /// Longest name the server accepts with a transaction (`cashierName`).
  static const int cashierNameMaxLength = 60;

  // ---------------------------------------------------------------------------
  // Home and display
  // ---------------------------------------------------------------------------

  /// The 7-day chart at the bottom of Home.
  static const bool showHomeChart = true;
  static const int homeChartDays = 7;

  /// Cap on the phone's text size. Every screen is tested at this scale on a
  /// 360 dp wide phone.
  static const double maxTextScale = 2.0;

  /// The bottom tab labels grow only up to this scale, so four tabs fit.
  static const double maxNavLabelTextScale = 1.3;

  /// The same for the axis labels of the Home chart.
  static const double maxChartLabelTextScale = 1.3;
}

final RegExp _embeddedIdPattern = RegExp(r'(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}');

/// Default QR parser: trims the payload and, when the ID is embedded in a
/// longer string (URL, JSON, labelled text), extracts it.
String? defaultQrPayloadParser(String rawPayload) {
  final trimmed = rawPayload.trim();
  if (trimmed.isEmpty) return null;
  final upper = trimmed.toUpperCase();
  final embedded = _embeddedIdPattern.firstMatch(upper);
  if (embedded != null) return embedded.group(0);
  return upper;
}

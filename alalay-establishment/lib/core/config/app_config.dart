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
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 30);

  /// Retries for idempotent requests (GET) on timeouts and connection errors.
  /// Saving is never retried on its own: the cashier taps Save again, and the
  /// same `clientRequestId` keeps it from being saved twice.
  static const int maxRetries = 2;

  // The temporary login bypass lives on the server (`ALLOW_BYPASS_AUTH` in
  // alalay-backend/.env). The app always calls `POST /auth/login` and gets a
  // real token either way; the server reports `authMode: "bypass"` while it
  // is on, and refuses to start with it in production.

  // ---------------------------------------------------------------------------
  // Business time and discount rules
  // ---------------------------------------------------------------------------

  /// Asia/Manila is UTC+8 with no daylight saving time. "Today" and every
  /// date on screen follow business time, whatever the phone's time zone.
  static const Duration businessTimeOffset = Duration(hours: 8);

  /// First day of the BNPC week (backend `WEEK_STARTS_ON`).
  static const int weekStartsOn = DateTime.monday;

  /// JAO 24-02: ₱125.00 of BNPC discount per week. Used only when the card
  /// check did not send the cap (`bnpcWeeklyCapCentavos`).
  static const double bnpcWeeklyCapDiscount = 125.00;
  static const bool bnpcCarryOver = false;

  /// Pesos. Differences at or below this are treated as equal.
  static const double amountTolerance = 0.01;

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

  /// When false, values read from the photo cannot be changed and the
  /// cashier can only retake. [OPEN H6]
  static const bool allowCashierOcrCorrection = true;

  /// [OPEN]
  static const ItemCategorySource itemCategorySource =
      ItemCategorySource.receiptKeywords;

  /// Photos of one receipt that may come out unclear. After the last one,
  /// the cashier types the values and the record is saved for review.
  static const int receiptPhotoAttempts = 2;

  /// Same receipt number at the same establishment. [SUGGESTION]
  /// Must match `ENABLE_DUPLICATE_RECEIPT_CHECK` on the server, which answers
  /// the save with 409 `DUPLICATE_RECEIPT`. When on, the app reads the
  /// receipt number and sends it.
  static const bool enableDuplicateReceiptCheck = false;

  /// When false, the receipt photo is deleted right after OCR and only the
  /// values are kept and sent. [OPEN O9]
  static const bool storeReceiptImage = true;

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
  // Establishment PIN
  // ---------------------------------------------------------------------------

  static const int pinMinLength = 4;
  static const int pinMaxLength = 6;
  static const int pinMaxAttempts = 5;
  static const Duration pinLockoutDuration = Duration(seconds: 30);

  /// How long a correct PIN keeps the cashier list editor open.
  static const Duration pinUnlockWindow = Duration(minutes: 5);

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

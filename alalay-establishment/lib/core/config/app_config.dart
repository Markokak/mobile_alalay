/// Where the app takes item categories from for the legal-limit check. [OPEN]
enum ItemCategorySource {
  /// Derive categories from the establishment's business type
  /// (Pharmacy → medicine, Grocery → BNPC).
  establishmentBusinessType,

  /// Derive categories from keywords printed on the receipt.
  receiptKeywords,
}

/// Turns a raw QR payload into an ID number, or returns null when the
/// payload holds no usable ID.
typedef QrPayloadParser = String? Function(String rawPayload);

/// Single source of truth for business rules, API environment settings and
/// open decisions. Pending laws or policy changes are applied here only.
abstract final class AppConfig {
  // ---------------------------------------------------------------------------
  // API environment
  // ---------------------------------------------------------------------------

  /// Set per build: `--dart-define=API_BASE_URL=https://staging.example/v1`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.alalay-qc.local/v1',
  );
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 30);

  /// Retries for idempotent requests (GET) on timeouts and connection errors.
  static const int maxRetries = 2;

  // The temporary login bypass lives on the server (`ALLOW_BYPASS_AUTH` in
  // alalay-backend/.env). The app always calls `POST /auth/login` and gets a
  // real token either way; the server reports `authMode: "bypass"` while it
  // is on, and refuses to start with it in production.

  // ---------------------------------------------------------------------------
  // Discount rules
  // ---------------------------------------------------------------------------

  /// SC / PWD discount, RA 9994 and RA 7277 as amended.
  static const double discountRateSpecial = 0.20;

  /// Basic necessities and prime commodities (BNPC) discount, JAO 24-02.
  static const double discountRateBnpc = 0.05;
  static const double bnpcWeeklyCapDiscount = 125.00;
  static const double bnpcWeeklyCapPurchases = 2500.00;
  static const bool bnpcCarryOver = false;

  /// First day of the BNPC week. [SUGGESTION]
  static const int weekStartsOn = DateTime.monday;

  // ---------------------------------------------------------------------------
  // Cardholder ID
  // ---------------------------------------------------------------------------

  /// ID number format. [OPEN O1]
  static const String idNumberPattern = r'^(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}$';
  static final RegExp idNumberRegExp = RegExp(idNumberPattern);
  static const String idNumberHint =
      'Use the format SC-XXXX-0000-0000 or PWD-XXXX-0000-0000.';

  /// Extracts the ID number from a QR payload. [SUGGESTION]
  static const QrPayloadParser qrPayloadParser = defaultQrPayloadParser;

  /// Digits left visible when an ID number is masked.
  static const int maskVisibleDigits = 3;

  /// Show the cardholder's display name in results and history.
  static const bool showCardholderName = true;

  // ---------------------------------------------------------------------------
  // Receipt OCR
  // ---------------------------------------------------------------------------

  /// When false, OCR values are read-only and the cashier can only retake.
  /// [OPEN H6]
  static const bool allowCashierOcrCorrection = true;

  /// [OPEN]
  static const ItemCategorySource itemCategorySource =
      ItemCategorySource.establishmentBusinessType;

  /// Same receipt number at the same establishment. [SUGGESTION]
  /// Must match `ENABLE_DUPLICATE_RECEIPT_CHECK` on the server, which answers
  /// the save with 409 `DUPLICATE_RECEIPT`. When on, the app reads the
  /// receipt number and sends it.
  static const bool enableDuplicateReceiptCheck = false;

  /// Pesos. Differences at or below this are treated as equal.
  static const double amountTolerance = 0.01;

  /// When false, the receipt photo is deleted right after OCR and only the
  /// extracted values are kept and sent. [OPEN O9]
  static const bool storeReceiptImage = true;

  /// Image quality gate applied before and after OCR.
  static const int minReceiptImageShortSide = 600;
  static const double minReceiptBrightness = 0.15;
  static const double maxReceiptBrightness = 0.95;
  static const int minReceiptTextLines = 5;

  /// Longest edge requested from the camera or gallery, in pixels.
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
  // Home
  // ---------------------------------------------------------------------------

  static const bool showHomeChart = true;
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

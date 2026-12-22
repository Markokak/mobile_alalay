/// Single source of truth for business values, API settings and display
/// rules. Values the server sends (BNPC cap, week range) always win; the
/// fallbacks here are used only when no server value is available.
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
  static const int maxRetries = 2;

  // The temporary login bypass lives on the server (`ALLOW_BYPASS_AUTH` in
  // alalay-backend/.env). The app always calls the real endpoints; the server
  // reports `authMode: "bypass"` while it is on.

  // ---------------------------------------------------------------------------
  // Cardholder ID
  // ---------------------------------------------------------------------------

  /// ID number format, same as the backend `ID_NUMBER_PATTERN`. [OPEN O1]
  static const String idNumberPattern = r'^(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}$';
  static final RegExp idNumberRegExp = RegExp(idNumberPattern);

  /// Example shown in the ID number hint (same in every language).
  static const String idNumberExample = 'SC-XXXX-0000-0000';

  /// Characters left visible when an ID number is masked.
  static const int maskVisibleDigits = 3;

  // ---------------------------------------------------------------------------
  // Business time and BNPC (fallbacks; the server's values are used first)
  // ---------------------------------------------------------------------------

  /// Asia/Manila is UTC+8 with no daylight saving time. Dates are shown in
  /// business time whatever the phone's time zone.
  static const Duration businessTimeOffset = Duration(hours: 8);

  /// First day of the BNPC week (backend `WEEK_STARTS_ON`).
  static const int weekStartsOn = DateTime.monday;

  /// JAO 24-02: ₱125.00 of BNPC discount per week on up to ₱2,500.00 of
  /// purchases. Backend `BNPC_WEEKLY_CAP_*`.
  static const int bnpcWeeklyCapDiscountCentavos = 12500;
  static const int bnpcWeeklyCapPurchasesCentavos = 250000;

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  /// Same minimum as the backend claim check.
  static const int passwordMinLength = 8;

  // ---------------------------------------------------------------------------
  // QR code
  // ---------------------------------------------------------------------------

  /// Raise screen brightness while the QR is shown on the My Card tab too,
  /// not only in the full-screen view.
  static const bool boostBrightnessOnCardTab = false;

  /// Brightness used while the full-screen QR is shown (0.0 to 1.0).
  static const double qrBrightness = 1.0;

  // ---------------------------------------------------------------------------
  // Text size (Settings)
  // ---------------------------------------------------------------------------

  /// "Large" and "Largest" multiply the phone's own text size.
  static const double textSizeLargeFactor = 1.15;
  static const double textSizeLargestFactor = 1.3;

  /// Cap on the combined text scale (phone setting times the app setting).
  /// Every screen is tested at this scale on a 360 dp wide phone.
  static const double maxTextScale = 2.0;

  /// The bottom tab labels grow only up to this scale, so four tabs fit.
  static const double maxNavLabelTextScale = 1.3;

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  /// Backend default and below its maximum (100 for transactions, 50 for
  /// announcements, 100 for establishments).
  static const int transactionsPageSize = 20;
  static const int announcementsPageSize = 20;
  static const int establishmentsPageSize = 20;

  /// Latest transactions and announcements shown on Home.
  static const int homeRecentCount = 3;

  /// History search and the store filter run on the phone, over the
  /// holder's whole history: it is loaded in pages of
  /// [historySearchPageSize] (the backend maximum), up to
  /// [historySearchMaxItems] purchases.
  static const int historySearchPageSize = 100;
  static const int historySearchMaxItems = 1000;

  /// Wait after the last key press before a search runs (History, stores).
  static const Duration searchDebounce = Duration(milliseconds: 400);

  /// Earliest year the History date picker offers.
  static const int historyFirstYear = 2020;
}

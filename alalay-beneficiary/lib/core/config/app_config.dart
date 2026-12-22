import '../../features/profile/domain/card_type.dart';

/// Single source of truth for business values, API settings and display
/// rules. Values the server sends (BNPC cap, week range) always win; the
/// fallbacks here are used only when no server value is available.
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
  static const String idNumberHint =
      'As printed on your card, e.g. SC-XXXX-0000-0000';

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
  // Discount rules shown on the digital ID
  // ---------------------------------------------------------------------------

  static String specialDiscountRule(CardType type) => switch (type) {
    CardType.sc =>
      '20% discount and VAT exemption on qualified goods and services '
          '(RA 9994).',
    CardType.pwd =>
      '20% discount and VAT exemption on qualified goods and services '
          '(RA 7277, as amended by RA 10754).',
  };

  /// [capText] and [purchasesText] are formatted peso amounts.
  static String bnpcRule(String capText, String purchasesText) =>
      '5% discount on basic necessities and prime commodities, up to '
      '$capText of discount per week on $purchasesText of purchases '
      '(JAO 24-02).';

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  /// Same minimum as the backend claim check.
  static const int passwordMinLength = 8;

  // ---------------------------------------------------------------------------
  // QR code
  // ---------------------------------------------------------------------------

  /// Raise screen brightness while the QR is on the Home screen too, not only
  /// in the full-screen view.
  static const bool boostBrightnessOnHome = false;

  /// Brightness used while the full-screen QR is shown (0.0 to 1.0).
  static const double qrBrightness = 1.0;

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  /// Backend default and below its maximum (100 for transactions, 50 for
  /// announcements).
  static const int transactionsPageSize = 20;
  static const int announcementsPageSize = 20;
}

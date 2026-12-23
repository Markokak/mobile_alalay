import 'package:flutter/foundation.dart';

/// Single source of truth for API settings and display rules. The weekly
/// BNPC limit and its week come from the server.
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
  static const Duration sendTimeout = Duration(seconds: 30);

  /// Retries for idempotent requests (GET) on timeouts and connection errors.
  static const int maxRetries = 2;

  // ---------------------------------------------------------------------------
  // Cardholder ID
  // ---------------------------------------------------------------------------

  /// The ID number in the QR code of a printed card. The code may hold more
  /// text around it (a link, for example). Same rule as the Establishment App
  /// and the backend `ID_NUMBER_PATTERN`. [OPEN O1]
  static final RegExp idNumberInQrCode = RegExp(
    r'(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}',
  );

  /// Characters left visible when an ID number is masked.
  static const int maskVisibleDigits = 3;

  // ---------------------------------------------------------------------------
  // Business time
  // ---------------------------------------------------------------------------

  /// Asia/Manila is UTC+8 with no daylight saving time. Dates are shown in
  /// business time whatever the phone's time zone.
  static const Duration businessTimeOffset = Duration(hours: 8);

  // ---------------------------------------------------------------------------
  // PIN
  // ---------------------------------------------------------------------------

  /// SAMPLE length. Must match `CARDHOLDER_PIN_LENGTH` on the server.
  static const int pinLength = 6;

  /// How often the PIN is asked. The phone counts with its own clock; the
  /// server counts too (`CARDHOLDER_PIN_VALID_DAYS`) and can ask earlier.
  static const int pinValidDays = 7;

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

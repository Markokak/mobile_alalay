import 'package:intl/intl.dart';

import '../config/app_config.dart';

/// Formats API instants (UTC) in business time, Asia/Manila (UTC+8, no DST),
/// whatever the phone's time zone. Matches how the backend draws days and
/// BNPC weeks.
///
/// Month names follow the app language: the app sets `Intl.defaultLocale`,
/// and the formats are built per call so a language change shows at once.
abstract final class ManilaTime {
  static final RegExp _dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// The instant as a UTC `DateTime` whose fields read as Manila wall-clock
  /// values. Use only for formatting and day grouping.
  static DateTime wallClock(
    DateTime instant, {
    Duration offset = AppConfig.businessTimeOffset,
  }) => instant.toUtc().add(offset);

  /// `21 Dec 2026`
  static String date(DateTime instant) =>
      DateFormat('d MMM yyyy').format(wallClock(instant));

  /// `21 Dec 2026 · 3:05 PM`
  static String dateTime(DateTime instant) =>
      DateFormat('d MMM yyyy · h:mm a').format(wallClock(instant));

  /// `3:05 PM`
  static String time(DateTime instant) =>
      DateFormat('h:mm a').format(wallClock(instant));

  /// The Manila calendar day of [instant], as a date-only value.
  static DateTime day(DateTime instant) {
    final w = wallClock(instant);
    return DateTime.utc(w.year, w.month, w.day);
  }

  /// Week label from the server's `weekStart` (inclusive) and `weekEnd`
  /// (exclusive): `21 Dec – 27 Dec 2026`.
  static String weekRange(DateTime weekStart, DateTime weekEnd) {
    final first = wallClock(weekStart);
    final last = wallClock(weekEnd).subtract(const Duration(days: 1));
    return '${DateFormat('d MMM').format(first)} – '
        '${DateFormat('d MMM yyyy').format(last)}';
  }

  /// A calendar date as the API's `YYYY-MM-DD` (read by the server as a
  /// whole Manila day).
  static String queryDate(DateTime calendarDate) {
    String two(int n) => n.toString().padLeft(2, '0');
    final y = calendarDate.year.toString().padLeft(4, '0');
    return '$y-${two(calendarDate.month)}-${two(calendarDate.day)}';
  }

  /// A calendar date for display: `21 Dec 2026`.
  static String calendarDate(DateTime calendarDate) => DateFormat('d MMM yyyy')
      .format(
        DateTime.utc(calendarDate.year, calendarDate.month, calendarDate.day),
      );

  /// A `YYYY-MM-DD` value from the API (such as `expiryDate`) as a date-only
  /// UTC value; null when it is missing or not a real date.
  static DateTime? parseDateOnly(Object? value) {
    if (value is! String) return null;
    final m = _dateOnly.firstMatch(value.trim());
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final date = DateTime.utc(y, mo, d);
    // Reject values such as 2026-02-31 that DateTime would roll over.
    if (date.year != y || date.month != mo || date.day != d) return null;
    return date;
  }
}

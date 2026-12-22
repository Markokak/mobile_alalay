import 'package:intl/intl.dart';

import '../config/app_config.dart';

/// Formats API instants (UTC) in business time, Asia/Manila (UTC+8, no DST),
/// whatever the phone's time zone. Matches how the backend draws days and
/// BNPC weeks.
abstract final class ManilaTime {
  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy · h:mm a');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _query = DateFormat('yyyy-MM-dd');

  /// The instant as a UTC `DateTime` whose fields read as Manila wall-clock
  /// values. Use only for formatting and day grouping.
  static DateTime wallClock(
    DateTime instant, {
    Duration offset = AppConfig.businessTimeOffset,
  }) => instant.toUtc().add(offset);

  /// `21 Dec 2026`
  static String date(DateTime instant) => _date.format(wallClock(instant));

  /// `21 Dec 2026 · 3:05 PM`
  static String dateTime(DateTime instant) =>
      _dateTime.format(wallClock(instant));

  static String time(DateTime instant) => _time.format(wallClock(instant));

  /// The Manila calendar day of [instant], as a date-only value.
  static DateTime day(DateTime instant) {
    final w = wallClock(instant);
    return DateTime.utc(w.year, w.month, w.day);
  }

  /// `Today`, `Yesterday` or `21 Dec 2026`.
  static String dayLabel(DateTime instant, {DateTime? now}) {
    final today = day(now ?? DateTime.now());
    final diff = today.difference(day(instant)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return date(instant);
  }

  /// Week label from the server's `weekStart` (inclusive) and `weekEnd`
  /// (exclusive): `21 Dec – 27 Dec 2026`.
  static String weekRange(DateTime weekStart, DateTime weekEnd) {
    final first = wallClock(weekStart);
    final last = wallClock(weekEnd).subtract(const Duration(days: 1));
    return '${_dayMonth.format(first)} – ${_date.format(last)}';
  }

  /// A calendar date picked by the user, as the API's `YYYY-MM-DD` (read by
  /// the server as a whole Manila day).
  static String queryDate(DateTime calendarDate) => _query.format(
    DateTime.utc(calendarDate.year, calendarDate.month, calendarDate.day),
  );

  /// A calendar date for display: `21 Dec 2026`.
  static String calendarDate(DateTime calendarDate) => _date.format(
    DateTime.utc(calendarDate.year, calendarDate.month, calendarDate.day),
  );
}

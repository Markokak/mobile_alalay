import 'package:intl/intl.dart';

import '../config/app_config.dart';

abstract final class AppDates {
  static final DateFormat _dateTime = DateFormat('d MMM yyyy · HH:mm');
  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _time = DateFormat('HH:mm');
  static final DateFormat _weekday = DateFormat('EEE');

  /// `25 Nov 2026 · 10:42`
  static String dateTime(DateTime dt) => _dateTime.format(dt.toLocal());

  static String date(DateTime dt) => _date.format(dt.toLocal());

  static String time(DateTime dt) => _time.format(dt.toLocal());

  static String weekday(DateTime dt) => _weekday.format(dt.toLocal());

  /// `Today`, `Yesterday` or `25 Nov 2026`.
  static String dayLabel(DateTime dt, {DateTime? now}) {
    final today = startOfDay(now ?? DateTime.now());
    final day = startOfDay(dt.toLocal());
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return date(dt);
  }

  static DateTime startOfDay(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Start of the week containing [dt], using [AppConfig.weekStartsOn].
  static DateTime startOfWeek(
    DateTime dt, {
    int weekStartsOn = AppConfig.weekStartsOn,
  }) {
    final day = startOfDay(dt);
    final offset = (day.weekday - weekStartsOn + 7) % 7;
    return DateTime(day.year, day.month, day.day - offset);
  }
}

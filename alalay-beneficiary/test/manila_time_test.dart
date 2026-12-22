import 'package:alalay_beneficiary/core/utils/manila_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  // Server week: Monday 21 Dec 00:00 Manila = 20 Dec 16:00 UTC, to the next
  // Monday (exclusive).
  final weekStart = DateTime.utc(2026, 12, 20, 16);
  final weekEnd = DateTime.utc(2026, 12, 27, 16);

  test('week label uses Manila days and an exclusive end', () {
    expect(ManilaTime.weekRange(weekStart, weekEnd), '21 Dec – 27 Dec 2026');
  });

  test('dates are Manila dates whatever the phone time zone', () {
    // 16:30 UTC on 20 Dec is already 21 Dec in Manila.
    final instant = DateTime.utc(2026, 12, 20, 16, 30);
    expect(ManilaTime.date(instant), '21 Dec 2026');
    expect(ManilaTime.time(instant), '12:30 AM');
    expect(ManilaTime.day(instant), DateTime.utc(2026, 12, 21));
    // The same instant given as a local DateTime formats the same.
    expect(ManilaTime.date(instant.toLocal()), '21 Dec 2026');
  });

  test('date-only API values (expiryDate) are read as calendar dates', () {
    expect(ManilaTime.parseDateOnly('2030-12-31'), DateTime.utc(2030, 12, 31));
    expect(ManilaTime.parseDateOnly(' 2030-01-05 '), DateTime.utc(2030, 1, 5));
    expect(ManilaTime.parseDateOnly(null), isNull);
    expect(ManilaTime.parseDateOnly(''), isNull);
    expect(ManilaTime.parseDateOnly('2030-12-31T00:00:00Z'), isNull);
    expect(
      ManilaTime.parseDateOnly('2026-02-31'),
      isNull,
      reason: 'no rollover',
    );
    expect(ManilaTime.parseDateOnly(20301231), isNull);
  });

  test('calendar dates display without a time zone shift', () {
    expect(ManilaTime.calendarDate(DateTime.utc(2030, 12, 31)), '31 Dec 2030');
    expect(ManilaTime.calendarDate(DateTime(2030, 1, 1)), '1 Jan 2030');
  });

  test('month names follow the app language', () {
    addTearDown(() => Intl.defaultLocale = null);
    Intl.defaultLocale = 'fil';
    // Material's Filipino date symbols are loaded by the app at start; here
    // they are loaded by hand.
    return initializeDateFormatting('fil').then((_) {
      expect(
        ManilaTime.calendarDate(DateTime.utc(2030, 12, 31)),
        '31 Dis 2030',
      );
    });
  });

  test('picked calendar dates become YYYY-MM-DD query values', () {
    expect(ManilaTime.queryDate(DateTime(2026, 3, 4)), '2026-03-04');
    expect(ManilaTime.queryDate(DateTime(1955, 12, 31, 23, 59)), '1955-12-31');
  });
}

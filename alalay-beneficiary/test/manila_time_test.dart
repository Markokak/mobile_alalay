import 'package:alalay_beneficiary/core/utils/manila_time.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('day labels', () {
    final now = DateTime.utc(2026, 12, 21, 4); // 12:00 noon Manila
    expect(
      ManilaTime.dayLabel(DateTime.utc(2026, 12, 21, 1), now: now),
      'Today',
    );
    expect(
      ManilaTime.dayLabel(DateTime.utc(2026, 12, 20, 15), now: now),
      'Yesterday',
    );
    expect(
      ManilaTime.dayLabel(DateTime.utc(2026, 12, 18, 1), now: now),
      '18 Dec 2026',
    );
  });

  test('picked calendar dates become YYYY-MM-DD query values', () {
    expect(ManilaTime.queryDate(DateTime(2026, 3, 4)), '2026-03-04');
    expect(ManilaTime.queryDate(DateTime(1955, 12, 31, 23, 59)), '1955-12-31');
  });
}

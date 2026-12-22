import 'package:capstone_alalay/core/utils/manila_time.dart';
import 'package:capstone_alalay/core/utils/uuid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ManilaTime', () {
    test('the Manila day changes at 16:00 UTC', () {
      expect(
        ManilaTime.day(DateTime.utc(2026, 12, 21, 15, 59)),
        DateTime.utc(2026, 12, 21),
      );
      expect(
        ManilaTime.day(DateTime.utc(2026, 12, 21, 16)),
        DateTime.utc(2026, 12, 22),
      );
    });

    test('the phone time zone does not matter: the instant does', () {
      final utc = DateTime.utc(2026, 12, 21, 16, 30);
      expect(ManilaTime.day(utc.toLocal()), ManilaTime.day(utc));
      expect(ManilaTime.time(utc), '12:30 AM');
    });

    test('isSameDay compares Manila days', () {
      expect(
        ManilaTime.isSameDay(
          DateTime.utc(2026, 12, 21, 16, 10),
          DateTime.utc(2026, 12, 22, 15, 50),
        ),
        isTrue,
      );
    });

    test('startOfDay is 00:00 in Manila', () {
      expect(
        ManilaTime.startOfDay(DateTime.utc(2026, 12, 22)),
        DateTime.utc(2026, 12, 21, 16),
      );
    });

    test('dates from the API: real dates only', () {
      expect(
        ManilaTime.parseDateOnly('2030-12-31'),
        DateTime.utc(2030, 12, 31),
      );
      expect(ManilaTime.parseDateOnly('2026-02-31'), isNull);
      expect(ManilaTime.parseDateOnly('31/12/2030'), isNull);
      expect(ManilaTime.parseDateOnly(null), isNull);
    });

    test('query dates are YYYY-MM-DD', () {
      expect(ManilaTime.queryDate(DateTime.utc(2026, 1, 5)), '2026-01-05');
    });
  });

  group('newUuidV4 (clientRequestId)', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );

    test('is a version 4 UUID', () {
      for (var i = 0; i < 50; i++) {
        expect(newUuidV4(), matches(pattern));
      }
    });

    test('is new every time', () {
      final ids = {for (var i = 0; i < 1000; i++) newUuidV4()};
      expect(ids, hasLength(1000));
    });
  });
}

import 'package:amgad_courses_app/data/dhikr_list.dart';
import 'package:amgad_courses_app/services/reminder_planner.dart';
import 'package:amgad_courses_app/utils/time_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dailyFireTimes', () {
    test('skips today when its slot already passed', () {
      final now = DateTime(2026, 12, 7, 10, 0); // 10:00
      final times = dailyFireTimes(
        now: now,
        minutesSinceMidnight: 9 * 60,
        days: 3,
      );
      expect(times, [
        DateTime(2026, 12, 8, 9, 0),
        DateTime(2026, 12, 9, 9, 0),
        DateTime(2026, 12, 10, 9, 0),
      ]);
    });

    test('includes today when its slot is still ahead', () {
      final now = DateTime(2026, 12, 7, 8, 0);
      final times = dailyFireTimes(
        now: now,
        minutesSinceMidnight: 9 * 60,
        days: 2,
      );
      expect(times, [
        DateTime(2026, 12, 7, 9, 0),
        DateTime(2026, 12, 8, 9, 0),
      ]);
    });

    test('returns exactly the requested number of days', () {
      final times = dailyFireTimes(
        now: DateTime(2026, 12, 7, 8, 0),
        minutesSinceMidnight: 21 * 60,
        days: 7,
      );
      expect(times.length, 7);
      expect(times.every((t) => t.hour == 21 && t.minute == 0), true);
    });
  });

  group('dhikrForDay', () {
    test('is deterministic per day and non-empty', () {
      final day = DateTime(2026, 12, 7);
      expect(dhikrForDay(day), dhikrForDay(day));
      expect(dhikrForDay(day).isNotEmpty, true);
      expect(dailyDhikr.length, greaterThan(1));
    });
  });

  group('formatClockTime', () {
    test('formats morning and evening in Arabic 12-hour clock', () {
      expect(formatClockTime(9 * 60), '9:00 ص');
      expect(formatClockTime(21 * 60), '9:00 م');
      expect(formatClockTime(0), '12:00 ص');
      expect(formatClockTime(12 * 60 + 5), '12:05 م');
    });
  });
}

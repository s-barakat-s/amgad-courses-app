/// Pure, testable scheduling math for the daily reminders (Phase 4).
///
/// No plugin calls here — the notification service turns these into zoned
/// schedules. Keeping the math pure is what makes it unit-testable
/// without a device.
library;

/// The next [days] fire times at [minutesSinceMidnight] local time,
/// starting from [now]. Today's slot is included only if it is still in
/// the future; otherwise the window starts tomorrow.
List<DateTime> dailyFireTimes({
  required DateTime now,
  required int minutesSinceMidnight,
  int days = 7,
}) {
  final times = <DateTime>[];
  var date = DateTime(now.year, now.month, now.day);
  while (times.length < days) {
    final fire = date.add(Duration(minutes: minutesSinceMidnight));
    if (fire.isAfter(now)) times.add(fire);
    date = date.add(const Duration(days: 1));
  }
  return times;
}

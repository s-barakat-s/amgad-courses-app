/// Formats a playback position in seconds as `m:ss` or `h:mm:ss`.
String formatPosition(int totalSeconds) {
  final seconds = totalSeconds < 0 ? 0 : totalSeconds;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) {
    final mm = m.toString().padLeft(2, '0');
    return '$h:$mm:$ss';
  }
  return '$m:$ss';
}

/// Formats minutes-since-midnight as a 12-hour Arabic clock time,
/// e.g. `9:00 ص` / `9:00 م`.
String formatClockTime(int minutesSinceMidnight) {
  final total = minutesSinceMidnight % (24 * 60);
  final hour24 = total ~/ 60;
  final minute = total % 60;
  final period = hour24 < 12 ? 'ص' : 'م';
  var hour12 = hour24 % 12;
  if (hour12 == 0) hour12 = 12;
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}

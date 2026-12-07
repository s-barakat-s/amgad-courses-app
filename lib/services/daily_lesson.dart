import '../models/models.dart';

/// Decides which lesson is «درس اليوم» for a given day.
///
/// ── ADMIN SEAM ──────────────────────────────────────────────────────────
/// Barakat's decision (2026-12-07, QUESTIONS.md Q4): the daily lesson is
/// owned by an ADMIN ACCOUNT — the admin picks/schedules it. V1 has no
/// backend, so [LocalDailyLessonProvider] below computes a deterministic
/// local pick. When the admin backend lands, add a
/// `RemoteDailyLessonProvider` implementing this same interface and swap
/// it in [AppStore]; the home card and the notification service both read
/// through this seam only, so no other code changes.
/// ───────────────────────────────────────────────────────────────────────
abstract class DailyLessonProvider {
  /// The lesson suggested for [day] (date part only), or null when there
  /// is no available lesson.
  ///
  /// [availableLessons] are the course's unlocked, announced lessons for
  /// that day (the caller owns the unlock rules); [isCompleted] reports
  /// the student's local progress.
  Lesson? lessonForDay({
    required Course course,
    required DateTime day,
    required List<Lesson> availableLessons,
    required bool Function(Lesson lesson) isCompleted,
  });
}

/// Local, deterministic pick: cycles through the available lessons — the
/// same lesson all day, a (usually) different one the next day.
///
/// Incomplete lessons are preferred; once every available lesson is done
/// the cycle restarts over the completed ones (revision), so «درس اليوم»
/// never goes empty while the course has available lessons.
class LocalDailyLessonProvider implements DailyLessonProvider {
  const LocalDailyLessonProvider();

  @override
  Lesson? lessonForDay({
    required Course course,
    required DateTime day,
    required List<Lesson> availableLessons,
    required bool Function(Lesson lesson) isCompleted,
  }) {
    if (availableLessons.isEmpty) return null;
    final pending =
        availableLessons.where((l) => !isCompleted(l)).toList();
    final pool = pending.isNotEmpty ? pending : availableLessons;
    final dayNumber = _dayNumber(day);
    return pool[dayNumber % pool.length];
  }

  /// Days since a fixed epoch — stable across restarts (date part only,
  /// local time).
  static int _dayNumber(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return date.difference(DateTime(2026, 1, 1)).inDays;
  }
}

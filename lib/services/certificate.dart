/// Certificate eligibility and unlock rule (Phase 5).
///
/// Barakat's rule (see QUESTIONS.md Q6): the certificate unlocks when ALL
/// AVAILABLE lessons of a course are complete — it does not wait for the
/// course's final lesson number (e.g. lesson 17 of the Ramadan course).
/// "Available" = unlocked on the given day AND announced (has a title and a
/// video), i.e. the same set [AppStore.availableLessonsOn] returns.
/// Lessons that are still locked or unannounced do not count, and a course
/// with no available lesson yet never unlocks its certificate.
library;

import '../models/models.dart';

/// Status of a course's certificate.
class CertificateStatus {
  final int done;
  final int total;

  const CertificateStatus({required this.done, required this.total});

  bool get unlocked => total > 0 && done == total;

  int get remaining => total - done;
}

/// Computes the certificate status from the available lessons and the set
/// of completed lesson ids. Pure — unit-tested in certificate_test.dart.
CertificateStatus certificateStatus({
  required List<Lesson> availableLessons,
  required Set<String> completedLessonIds,
}) {
  var done = 0;
  for (final lesson in availableLessons) {
    if (completedLessonIds.contains(lesson.id)) done++;
  }
  return CertificateStatus(done: done, total: availableLessons.length);
}

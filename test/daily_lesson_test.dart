import 'package:amgad_courses_app/models/models.dart';
import 'package:amgad_courses_app/services/daily_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

Course _course() => Course(
      id: 'c1',
      title: 'دورة تجريبية',
      description: '',
      phases: [
        Phase(
          id: 'p1',
          title: 'المرحلة ١',
          lessons: [
            Lesson(id: 'l1', title: 'الدرس الأول', youtubeId: 'a'),
            Lesson(id: 'l2', title: 'الدرس الثاني', youtubeId: 'b'),
            Lesson(id: 'l3', title: 'الدرس الثالث', youtubeId: 'c'),
          ],
        ),
      ],
    );

void main() {
  const provider = LocalDailyLessonProvider();
  final course = _course();
  final available = course.allLessons;

  test('same day always picks the same lesson', () {
    final day = DateTime(2026, 12, 7);
    final first = provider.lessonForDay(
      course: course,
      day: day,
      availableLessons: available,
      isCompleted: (_) => false,
    );
    final second = provider.lessonForDay(
      course: course,
      day: day,
      availableLessons: available,
      isCompleted: (_) => false,
    );
    expect(first?.id, second?.id);
  });

  test('the pick rotates across days', () {
    final picks = <String?>{};
    for (var d = 0; d < 10; d++) {
      picks.add(
        provider
            .lessonForDay(
              course: course,
              day: DateTime(2026, 12, 7 + d),
              availableLessons: available,
              isCompleted: (_) => false,
            )
            ?.id,
      );
    }
    expect(picks.length, greaterThan(1));
  });

  test('completed lessons are skipped while any remain', () {
    final pick = provider.lessonForDay(
      course: course,
      day: DateTime(2026, 12, 7),
      availableLessons: available,
      isCompleted: (l) => l.id == 'l1' || l.id == 'l2',
    );
    expect(pick?.id, 'l3');
  });

  test('when all are done the cycle restarts (revision)', () {
    final pick = provider.lessonForDay(
      course: course,
      day: DateTime(2026, 12, 7),
      availableLessons: available,
      isCompleted: (_) => true,
    );
    expect(pick, isNotNull);
  });

  test('returns null when no lesson is available', () {
    expect(
      provider.lessonForDay(
        course: course,
        day: DateTime(2026, 12, 7),
        availableLessons: [],
        isCompleted: (_) => false,
      ),
      isNull,
    );
  });
}

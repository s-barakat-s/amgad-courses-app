import 'package:amgad_courses_app/models/models.dart';
import 'package:amgad_courses_app/services/certificate.dart';
import 'package:amgad_courses_app/state/app_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Lesson> _lessons() => [
      Lesson(id: 'l1', title: 'الدرس الأول', youtubeId: 'a'),
      Lesson(id: 'l2', title: 'الدرس الثاني', youtubeId: 'b'),
    ];

void main() {
  group('certificateStatus (pure rule)', () {
    test('unlocks when every available lesson is complete', () {
      final status = certificateStatus(
        availableLessons: _lessons(),
        completedLessonIds: {'l1', 'l2'},
      );
      expect(status.unlocked, isTrue);
      expect(status.done, 2);
      expect(status.total, 2);
      expect(status.remaining, 0);
    });

    test('stays locked while any available lesson is incomplete', () {
      final status = certificateStatus(
        availableLessons: _lessons(),
        completedLessonIds: {'l1'},
      );
      expect(status.unlocked, isFalse);
      expect(status.done, 1);
      expect(status.remaining, 1);
    });

    test('never unlocks when no lesson is available yet', () {
      final status = certificateStatus(
        availableLessons: const [],
        completedLessonIds: const {},
      );
      expect(status.unlocked, isFalse);
      expect(status.total, 0);
    });

    test('completions of non-available lessons do not count', () {
      final status = certificateStatus(
        availableLessons: _lessons(),
        completedLessonIds: {'l1', 'locked-later'},
      );
      expect(status.unlocked, isFalse);
      expect(status.done, 1);
    });
  });

  group('AppStore.certificateStatus (Ramadan 1448)', () {
    test('unlocks after the two available lessons are completed', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AppStore();
      await store.load();
      final course = store.courseById('ramadan-1448')!;
      // A date safely after the two lessons' unlock (22 Jumada II 1448).
      final day = DateTime(2027, 1, 1);

      var status = store.certificateStatus(course, day);
      expect(status.total, 2); // only lessons 1-2 are available
      expect(status.unlocked, isFalse);

      await store.setCompleted('ramadan-1448-l1', true);
      status = store.certificateStatus(course, day);
      expect(status.unlocked, isFalse);

      await store.setCompleted('ramadan-1448-l2', true);
      status = store.certificateStatus(course, day);
      expect(status.unlocked, isTrue);
      expect(status.done, 2);
    });
  });
}

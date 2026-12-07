import 'package:amgad_courses_app/models/models.dart';
import 'package:amgad_courses_app/services/search.dart';
import 'package:flutter_test/flutter_test.dart';

Course _course() => Course(
      id: 'c1',
      title: 'الاستعداد لرمضان ١٤٤٨',
      description: 'دورة مجانية أسبوعية من الشيخ أمجد سمير',
      phases: [
        Phase(
          id: 'p1',
          title: 'التمهيد',
          lessons: [
            Lesson(id: 'l1', title: 'الاستعداد لرمضان', youtubeId: 'a'),
            Lesson(
              id: 'l2',
              title: 'الأشهر الحُرم وقضية الاختيار',
              youtubeId: 'b',
            ),
          ],
        ),
      ],
    );

void main() {
  final courses = [_course()];
  final notes = [
    Note(
      id: 'n1',
      courseId: 'c1',
      lessonId: 'l1',
      second: 30,
      text: 'النية قبل العمل — الإخلاص أول خطوة',
      createdAt: DateTime(2026, 12, 7, 10, 0),
    ),
  ];

  test('finds a lesson by its title', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'الأشهر',
    );
    expect(results.lessons.length, 1);
    expect(results.lessons.first.lesson?.id, 'l2');
  });

  test('finds a course by its title', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'رمضان',
    );
    expect(results.courses.length, 1);
    expect(results.lessons.length, 1); // lesson 1 title also matches
  });

  test('finds a note by its text', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'الإخلاص',
    );
    expect(results.notes.length, 1);
    expect(results.notes.first.note?.id, 'n1');
  });

  test('Arabic normalization: plain alef finds hamzated alef', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'الاشهر', // plain alef, no hamza
    );
    expect(results.lessons.length, 1);
    expect(results.lessons.first.lesson?.id, 'l2');
  });

  test('Arabic normalization: teh marbuta matches heh', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'النيه', // heh instead of teh marbuta
    );
    expect(results.notes.length, 1);
  });

  test('blank query returns no results', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: '   ',
    );
    expect(results.isEmpty, isTrue);
  });

  test('no match returns empty results', () {
    final results = searchCatalog(
      courses: courses,
      notes: notes,
      query: 'زكاة الفطر',
    );
    expect(results.isEmpty, isTrue);
  });
}

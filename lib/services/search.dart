/// In-app search across courses, lessons and notes (Phase 5), mirroring
/// the site's instant search on amgadsamir.com.
///
/// Matching is substring-based on Arabic-normalized text so that a query
/// typed with plain alef finds «أمجد», and «مدرسة» finds «مدرسه»:
/// diacritics and tatweel are stripped, أ/إ/آ collapse to ا, ة to ه,
/// and ى to ي. Pure — unit-tested in search_test.dart.
library;

import '../models/models.dart';

/// One search hit: a course, a lesson (with its course), or a note (with
/// its course and lesson, when the lesson still exists).
class SearchHit {
  final Course course;
  final Lesson? lesson;
  final Note? note;

  const SearchHit({required this.course, this.lesson, this.note});

  bool get isCourse => lesson == null && note == null;
  bool get isLesson => lesson != null && note == null;
  bool get isNote => note != null;
}

class SearchResults {
  final List<SearchHit> courses;
  final List<SearchHit> lessons;
  final List<SearchHit> notes;

  const SearchResults({
    this.courses = const [],
    this.lessons = const [],
    this.notes = const [],
  });

  bool get isEmpty =>
      courses.isEmpty && lessons.isEmpty && notes.isEmpty;

  int get totalCount =>
      courses.length + lessons.length + notes.length;
}

/// Normalizes Arabic text for search: strips diacritics/tatweel and
/// collapses common letter variants.
String normalizeArabic(String input) {
  var text = input;
  // Diacritics (tashkeel) U+064B–U+0652 and tatweel U+0640.
  text = text.replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
  text = text
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
  return text.trim();
}

bool _matches(String haystack, String normalizedQuery) {
  if (normalizedQuery.isEmpty) return false;
  return normalizeArabic(haystack).contains(normalizedQuery);
}

/// Searches [courses] (title/description), their lessons (title) and
/// [notes] (text). A blank query returns empty results.
SearchResults searchCatalog({
  required List<Course> courses,
  required List<Note> notes,
  required String query,
}) {
  final q = normalizeArabic(query);
  if (q.isEmpty) return const SearchResults();

  final courseHits = <SearchHit>[];
  final lessonHits = <SearchHit>[];
  for (final course in courses) {
    if (_matches(course.title, q) || _matches(course.description, q)) {
      courseHits.add(SearchHit(course: course));
    }
    for (final lesson in course.allLessons) {
      final title = lesson.title;
      if (title != null && _matches(title, q)) {
        lessonHits.add(SearchHit(course: course, lesson: lesson));
      }
    }
  }

  final noteHits = <SearchHit>[];
  for (final note in notes) {
    if (!_matches(note.text, q)) continue;
    final course = _courseById(courses, note.courseId);
    if (course == null) continue;
    noteHits.add(SearchHit(
      course: course,
      lesson: course.lessonById(note.lessonId),
      note: note,
    ));
  }

  return SearchResults(
    courses: courseHits,
    lessons: lessonHits,
    notes: noteHits,
  );
}

Course? _courseById(List<Course> courses, String id) {
  for (final course in courses) {
    if (course.id == id) return course;
  }
  return null;
}

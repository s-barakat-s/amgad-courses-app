import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/course_repository.dart';
import '../models/models.dart';
import '../services/certificate.dart' as cert;
import '../services/daily_lesson.dart';

/// App-wide state: bundled courses + on-device user data.
///
/// Notes, progress and the pinned course are persisted as JSON in
/// SharedPreferences. There are no accounts and no server in V1.
class AppStore extends ChangeNotifier {
  static const _notesKey = 'notes_v1';
  static const _progressKey = 'progress_v1';
  static const _pinnedKey = 'pinned_course_id';
  static const _lessonReminderEnabledKey = 'daily_lesson_reminder_v1';
  static const _lessonReminderTimeKey = 'daily_lesson_reminder_time_v1';
  static const _dhikrReminderEnabledKey = 'daily_dhikr_reminder_v1';
  static const _certificateNameKey = 'certificate_name_v1';
  static const _darkModeKey = 'dark_mode_v1';
  static const _textScaleKey = 'text_scale_v1';

  /// Font-size choices offered in Settings (Phase 5).
  static const List<double> textScaleOptions = [0.85, 1.0, 1.15, 1.3];
  static const double defaultTextScale = 1.0;

  /// Default time of the «درس اليوم» reminder (09:00) — see QUESTIONS.md Q4.
  static const int defaultLessonReminderMinutes = 9 * 60;

  final CourseRepository _repository = CourseRepository();

  List<Course> courses = [];
  final List<Note> notes = [];
  final Map<String, LessonProgress> progress = {};
  String? pinnedCourseId;

  /// Daily reminders (Phase 4): lesson reminder ON at 09:00 by default,
  /// dhikr reminder OFF by default.
  bool dailyLessonReminderEnabled = true;
  int dailyLessonReminderMinutes = defaultLessonReminderMinutes;
  bool dailyDhikrReminderEnabled = false;

  /// Certificate name, typed by hand (Phase 5, QUESTIONS.md Q6):
  /// no accounts in V1, so the name on the certificate is manual.
  String certificateName = '';

  /// Appearance (Phase 5): dark mode off by default (the app's
  /// long-standing look is the light theme), font size 1.0.
  bool darkMode = false;
  double textScale = defaultTextScale;

  /// The daily-lesson provider seam (see DailyLessonProvider): today the
  /// local deterministic pick; the admin backend plugs in here later.
  final DailyLessonProvider dailyLessonProvider =
      const LocalDailyLessonProvider();

  bool _loaded = false;
  bool get isLoaded => _loaded;

  /// Today's date in the Hijri calendar (drives lesson unlocking).
  HijriDate get todayHijri {
    final h = HijriCalendar.fromDate(DateTime.now());
    return HijriDate(h.hYear, h.hMonth, h.hDay);
  }

  Future<void> load() async {
    courses = _repository.loadCourses();
    final prefs = await SharedPreferences.getInstance();

    final notesRaw = prefs.getString(_notesKey);
    if (notesRaw != null) {
      final list = jsonDecode(notesRaw) as List<dynamic>;
      notes
        ..clear()
        ..addAll(list.map(
          (e) => Note.fromJson(e as Map<String, dynamic>),
        ));
    }

    final progressRaw = prefs.getString(_progressKey);
    if (progressRaw != null) {
      final map = jsonDecode(progressRaw) as Map<String, dynamic>;
      progress
        ..clear()
        ..addEntries(map.entries.map(
          (e) => MapEntry(
            e.key,
            LessonProgress.fromJson(e.value as Map<String, dynamic>),
          ),
        ));
    }

    pinnedCourseId = prefs.getString(_pinnedKey) ?? featuredCourse?.id;
    dailyLessonReminderEnabled =
        prefs.getBool(_lessonReminderEnabledKey) ?? true;
    dailyLessonReminderMinutes =
        prefs.getInt(_lessonReminderTimeKey) ?? defaultLessonReminderMinutes;
    dailyDhikrReminderEnabled =
        prefs.getBool(_dhikrReminderEnabledKey) ?? false;
    certificateName = prefs.getString(_certificateNameKey) ?? '';
    darkMode = prefs.getBool(_darkModeKey) ?? false;
    textScale = prefs.getDouble(_textScaleKey) ?? defaultTextScale;
    _loaded = true;
    notifyListeners();
  }

  // ----- Courses -----------------------------------------------------------

  Course? get featuredCourse {
    for (final course in courses) {
      if (course.isFeatured) return course;
    }
    return courses.isEmpty ? null : courses.first;
  }

  Course? get pinnedCourse {
    for (final course in courses) {
      if (course.id == pinnedCourseId) return course;
    }
    return featuredCourse;
  }

  Course? courseById(String id) {
    for (final course in courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  Future<void> pinCourse(String courseId) async {
    pinnedCourseId = courseId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinnedKey, courseId);
    notifyListeners();
  }

  // ----- Progress ----------------------------------------------------------

  LessonProgress progressOf(String lessonId) =>
      progress[lessonId] ?? const LessonProgress();

  ({int done, int total}) courseProgress(Course course) {
    var done = 0;
    for (final lesson in course.allLessons) {
      if (progressOf(lesson.id).completed) done++;
    }
    return (done: done, total: course.allLessons.length);
  }

  /// First unlocked lesson that is not completed yet, in course order.
  Lesson? nextLesson(Course course) {
    final today = todayHijri;
    for (final lesson in course.allLessons) {
      if (lesson.isUnlockedOn(today) && !progressOf(lesson.id).completed) {
        return lesson;
      }
    }
    return null;
  }

  /// «درس اليوم»: the next lesson of the pinned course.
  Lesson? get lessonOfTheDay => lessonForDay();

  /// Deterministic «درس اليوم» for [day] (today by default): the same
  /// lesson all day, changes the next day. Reads through the daily-lesson
  /// provider seam — the admin backend will plug in here later.
  Lesson? lessonForDay([DateTime? day]) {
    final course = pinnedCourse;
    if (course == null) return null;
    final date = day ?? DateTime.now();
    return dailyLessonProvider.lessonForDay(
      course: course,
      day: date,
      availableLessons: availableLessonsOn(course, date),
      isCompleted: (l) => progressOf(l.id).completed,
    );
  }

  /// Lessons of [course] that are unlocked and announced on [day]
  /// (Hijri unlock rules apply).
  List<Lesson> availableLessonsOn(Course course, DateTime day) {
    final h = HijriCalendar.fromDate(day);
    final hijri = HijriDate(h.hYear, h.hMonth, h.hDay);
    return course.allLessons
        .where(
          (l) =>
              l.isUnlockedOn(hijri) &&
              l.title != null &&
              l.youtubeId != null,
        )
        .toList();
  }

  // ----- Certificate (Phase 5) --------------------------------------------

  /// Certificate status of [course] on [day] (today by default):
  /// unlocked when ALL available lessons are complete — it does not wait
  /// for the course's final lesson number (QUESTIONS.md Q6).
  cert.CertificateStatus certificateStatus(Course course, [DateTime? day]) {
    final available = availableLessonsOn(course, day ?? DateTime.now());
    return cert.certificateStatus(
      availableLessons: available,
      completedLessonIds: {
        for (final lesson in available)
          if (progressOf(lesson.id).completed) lesson.id,
      },
    );
  }

  /// The name printed on the certificate (typed by hand — no accounts).
  Future<void> setCertificateName(String name) async {
    certificateName = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_certificateNameKey, certificateName);
    notifyListeners();
  }

  // ----- Appearance (Phase 5) ----------------------------------------------

  Future<void> setDarkMode(bool enabled) async {
    darkMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, enabled);
    notifyListeners();
  }

  Future<void> setTextScale(double scale) async {
    textScale = scale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_textScaleKey, scale);
    notifyListeners();
  }

  // ----- Daily reminder settings (Phase 4) -------------------------------

  Future<void> setDailyLessonReminder({
    bool? enabled,
    int? minutesSinceMidnight,
  }) async {
    if (enabled != null) dailyLessonReminderEnabled = enabled;
    if (minutesSinceMidnight != null) {
      dailyLessonReminderMinutes = minutesSinceMidnight;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      _lessonReminderEnabledKey,
      dailyLessonReminderEnabled,
    );
    await prefs.setInt(_lessonReminderTimeKey, dailyLessonReminderMinutes);
    notifyListeners();
  }

  Future<void> setDailyDhikrReminder(bool enabled) async {
    dailyDhikrReminderEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dhikrReminderEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setCompleted(String lessonId, bool completed) async {
    progress[lessonId] = progressOf(lessonId).copyWith(completed: completed);
    await _saveProgress();
    notifyListeners();
  }

  Future<void> savePosition(String lessonId, int seconds) async {
    final current = progressOf(lessonId);
    if (current.lastPositionSeconds == seconds) return;
    progress[lessonId] = current.copyWith(lastPositionSeconds: seconds);
    await _saveProgress();
    // No notifyListeners: position changes are frequent and quiet.
  }

  // ----- Notes -------------------------------------------------------------

  List<Note> notesForLesson(String lessonId) {
    final list = notes.where((n) => n.lessonId == lessonId).toList()
      ..sort((a, b) => a.second.compareTo(b.second));
    return list;
  }

  List<Note> notesForCourse(String courseId) =>
      notes.where((n) => n.courseId == courseId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> addNote({
    required String courseId,
    required String lessonId,
    required int second,
    required String text,
  }) async {
    notes.add(Note(
      id: 'n${DateTime.now().microsecondsSinceEpoch}',
      courseId: courseId,
      lessonId: lessonId,
      second: second,
      text: text,
      createdAt: DateTime.now(),
    ));
    await _saveNotes();
    notifyListeners();
  }

  Future<void> deleteNote(String noteId) async {
    notes.removeWhere((n) => n.id == noteId);
    await _saveNotes();
    notifyListeners();
  }

  // ----- Housekeeping ------------------------------------------------------

  Future<void> resetAll() async {
    notes.clear();
    progress.clear();
    pinnedCourseId = featuredCourse?.id;
    certificateName = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_notesKey);
    await prefs.remove(_progressKey);
    await prefs.remove(_pinnedKey);
    await prefs.remove(_certificateNameKey);
    notifyListeners();
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _notesKey,
      jsonEncode(notes.map((n) => n.toJson()).toList()),
    );
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _progressKey,
      jsonEncode(progress.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }
}

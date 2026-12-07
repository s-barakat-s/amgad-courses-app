/// Core data models for the courses app.
///
/// Everything is local-first: course data ships bundled with the app and
/// user state (notes, progress) lives on the device only.
library;

/// A date in the Hijri calendar, used for the weekly unlock schedule.
class HijriDate implements Comparable<HijriDate> {
  final int year;
  final int month; // 1..12
  final int day; // 1..30

  const HijriDate(this.year, this.month, this.day);

  static const List<String> monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  @override
  int compareTo(HijriDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool isOnOrBefore(HijriDate other) => compareTo(other) <= 0;

  /// e.g. «١ رجب ١٤٤٨ هـ» (Western digits are kept for clarity in dates).
  String get label => '$day ${monthNames[month - 1]} $year هـ';

  Map<String, dynamic> toJson() => {'y': year, 'm': month, 'd': day};

  factory HijriDate.fromJson(Map<String, dynamic> json) =>
      HijriDate(json['y'] as int, json['m'] as int, json['d'] as int);

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// One lesson inside a phase.
class Lesson {
  final String id;

  /// Global lesson number inside its course (1-based), if numbered.
  final int? number;

  /// Null while the lesson is still locked and its title is not public yet.
  final String? title;

  final String? youtubeId;
  final String? summaryPdfUrl;
  final String? mindmapPdfUrl;
  final int? durationSeconds;

  /// First Hijri date on which the lesson becomes available.
  /// Null means "always available".
  final HijriDate? unlockDate;

  const Lesson({
    required this.id,
    this.number,
    this.title,
    this.youtubeId,
    this.summaryPdfUrl,
    this.mindmapPdfUrl,
    this.durationSeconds,
    this.unlockDate,
  });

  bool isUnlockedOn(HijriDate today) =>
      unlockDate == null || unlockDate!.isOnOrBefore(today);

  String get displayTitle => title ?? 'درس لم يُعلن عنه بعد';
}

/// A phase (module) of a course, e.g. «رجب».
class Phase {
  final String id;
  final String title;
  final List<Lesson> lessons;

  const Phase({required this.id, required this.title, required this.lessons});
}

/// A course: mirrors a series/playlist of the Sheikh, organised like the
/// courses on amgadsamir.com.
class Course {
  final String id;
  final String title;
  final String description;

  /// The featured course shown first and pinned by default.
  final bool isFeatured;

  /// Announced but not yet available in the app.
  final bool comingSoon;

  final List<Phase> phases;

  const Course({
    required this.id,
    required this.title,
    required this.description,
    this.isFeatured = false,
    this.comingSoon = false,
    this.phases = const [],
  });

  List<Lesson> get allLessons => [
        for (final phase in phases) ...phase.lessons,
      ];

  Lesson? lessonById(String lessonId) {
    for (final lesson in allLessons) {
      if (lesson.id == lessonId) return lesson;
    }
    return null;
  }
}

/// A timestamped study note attached to a lesson.
class Note {
  final String id;
  final String courseId;
  final String lessonId;

  /// Playback position in seconds the note refers to.
  final int second;
  final String text;
  final DateTime createdAt;

  const Note({
    required this.id,
    required this.courseId,
    required this.lessonId,
    required this.second,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'lessonId': lessonId,
        'second': second,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        courseId: json['courseId'] as String,
        lessonId: json['lessonId'] as String,
        second: json['second'] as int,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Per-lesson local progress: completion flag + last playback position.
class LessonProgress {
  final bool completed;
  final int lastPositionSeconds;

  const LessonProgress({this.completed = false, this.lastPositionSeconds = 0});

  LessonProgress copyWith({bool? completed, int? lastPositionSeconds}) =>
      LessonProgress(
        completed: completed ?? this.completed,
        lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
      );

  Map<String, dynamic> toJson() => {
        'completed': completed,
        'lastPositionSeconds': lastPositionSeconds,
      };

  factory LessonProgress.fromJson(Map<String, dynamic> json) => LessonProgress(
        completed: json['completed'] as bool? ?? false,
        lastPositionSeconds: json['lastPositionSeconds'] as int? ?? 0,
      );
}

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import 'certificate_screen.dart';
import 'course_screen.dart';
import 'lesson_screen.dart';
import 'search_screen.dart';

/// Home: pinned course with progress + next lesson, «درس اليوم»,
/// and the course library.
class HomeScreen extends StatelessWidget {
  final AppStore store;

  const HomeScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final pinned = store.pinnedCourse;
    final lessonOfDay = store.lessonOfTheDay;

    return Scaffold(
      appBar: AppBar(
        title: const Text('دورات الشيخ أمجد سمير'),
        actions: [
          IconButton(
            tooltip: 'بحث',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SearchScreen(store: store),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (pinned != null) _PinnedCourseCard(store: store, course: pinned),
          const SizedBox(height: 16),
          if (lessonOfDay != null && pinned != null)
            _LessonOfDayCard(store: store, course: pinned, lesson: lessonOfDay),
          const SizedBox(height: 24),
          Text(
            'مكتبة الدورات',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final course in store.courses)
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(course.title),
                subtitle: Text(
                  course.comingSoon
                      ? 'قريبًا'
                      : '${course.allLessons.length} درسًا',
                ),
                trailing: course.comingSoon
                    ? const Chip(label: Text('قريبًا'))
                    : const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CourseScreen(store: store, course: course),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PinnedCourseCard extends StatelessWidget {
  final AppStore store;
  final Course course;

  const _PinnedCourseCard({required this.store, required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = store.courseProgress(course);
    final next = store.nextLesson(course);
    final ratio = progress.total == 0 ? 0.0 : progress.done / progress.total;

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.push_pin,
                    size: 18, color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(width: 6),
                Text(
                  'دورتك المثبتة',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(course.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: ratio),
            const SizedBox(height: 8),
            Text('أنجزت ${progress.done} من ${progress.total} درسًا'),
            if (next != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text('الدرس التالي: ${next.displayTitle}'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LessonScreen(
                      store: store,
                      course: course,
                      lesson: next,
                    ),
                  ),
                ),
              ),
            ] else if (progress.total > 0 && progress.done == progress.total)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('أتممت جميع الدروس المتاحة — أحسنت!'),
              ),
            if (store.certificateStatus(course).unlocked) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.workspace_premium_outlined),
                label: const Text('عرض شهادة الإتمام'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CertificateScreen(
                      store: store,
                      course: course,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonOfDayCard extends StatelessWidget {
  final AppStore store;
  final Course course;
  final Lesson lesson;

  const _LessonOfDayCard({
    required this.store,
    required this.course,
    required this.lesson,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = store.progressOf(lesson.id);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.secondaryContainer,
          child: Icon(Icons.today_outlined,
              color: theme.colorScheme.onSecondaryContainer),
        ),
        title: const Text('درس اليوم'),
        subtitle: Text(
          progress.lastPositionSeconds > 0
              ? '${lesson.displayTitle} — أكمل من حيث توقفت'
              : lesson.displayTitle,
        ),
        trailing: const Icon(Icons.play_circle_fill),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonScreen(
              store: store,
              course: course,
              lesson: lesson,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import 'certificate_screen.dart';
import 'lesson_tile.dart';

/// Course page: progress header, pin action, and the phases with their
/// lessons (locked / available / completed), mirroring the site's layout.
class CourseScreen extends StatelessWidget {
  final AppStore store;
  final Course course;

  const CourseScreen({super.key, required this.store, required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = store.courseProgress(course);
    final ratio = progress.total == 0 ? 0.0 : progress.done / progress.total;
    final percent = (ratio * 100).round();
    final isPinned = store.pinnedCourseId == course.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(course.title),
        actions: [
          IconButton(
            tooltip: isPinned ? 'الدورة مثبتة' : 'تثبيت في الرئيسية',
            icon: Icon(isPinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () async {
              await store.pinCourse(course.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم تثبيت الدورة في الرئيسية')),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: ratio,
                      strokeWidth: 7,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                    Center(child: Text('$percent٪')),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('${progress.done} من ${progress.total} درسًا'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(course.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          _CertificateCard(store: store, course: course),
          if (course.comingSoon)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'هذه الدورة تُجهَّز الآن من مجالس الشيخ وستتوفر قريبًا '
                  'بنفس تنظيم الموقع: دروس مرتبة، تقدم، وملاحظات.',
                ),
              ),
            ),
          for (final phase in course.phases) ...[
            const SizedBox(height: 20),
            Text(phase.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (phase.lessons.isEmpty)
              const ListTile(
                leading: Icon(Icons.hourglass_empty),
                title: Text('لا دروس في هذه المرحلة'),
                subtitle: Text('مرحلة للحصاد والمراجعة كما في خطة الموقع'),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final lesson in phase.lessons)
                      LessonTile(store: store, course: course, lesson: lesson),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Certificate entry (Phase 5): shows the unlock state and opens the
/// certificate screen — locked or unlocked.
class _CertificateCard extends StatelessWidget {
  final AppStore store;
  final Course course;

  const _CertificateCard({required this.store, required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = store.certificateStatus(course);

    return Card(
      child: ListTile(
        leading: Icon(
          status.unlocked
              ? Icons.workspace_premium_outlined
              : Icons.lock_outline,
          color: theme.colorScheme.primary,
        ),
        title: const Text('شهادة الدورة'),
        subtitle: Text(
          status.unlocked
              ? 'أتممت جميع الدروس المتاحة — شهادتك جاهزة'
              : status.total == 0
                  ? 'تُفتح بعد إتمام الدروس المتاحة'
                  : 'أنجزت ${status.done} من ${status.total} درسًا متاحًا',
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CertificateScreen(store: store, course: course),
          ),
        ),
      ),
    );
  }
}

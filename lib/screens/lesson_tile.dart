import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import '../utils/time_format.dart';

/// One lesson row (Phase 1): shows completed / available / locked state
/// and lets the student mark a lesson completed — the toggle persists
/// on-device. The lesson page / player arrives in Phase 2, so tapping
/// an unlocked lesson shows a note for now.
class LessonTile extends StatelessWidget {
  final AppStore store;
  final Course course;
  final Lesson lesson;

  const LessonTile({
    super.key,
    required this.store,
    required this.course,
    required this.lesson,
  });

  @override
  Widget build(BuildContext context) {
    final unlocked = lesson.isUnlockedOn(store.todayHijri);
    final progress = store.progressOf(lesson.id);
    final theme = Theme.of(context);

    final Widget leading;
    if (!unlocked) {
      leading = CircleAvatar(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        child: Icon(Icons.lock_outline,
            size: 18, color: theme.colorScheme.onSurfaceVariant),
      );
    } else if (progress.completed) {
      leading = CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Icon(Icons.check,
            size: 18, color: theme.colorScheme.onPrimaryContainer),
      );
    } else {
      leading = CircleAvatar(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        child: Text(
          '${lesson.number ?? ''}',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }

    final String subtitle;
    if (!unlocked) {
      subtitle = 'يُفتح في ${lesson.unlockDate!.label}';
    } else if (progress.completed) {
      subtitle = 'اكتمل الدرس';
    } else if (progress.lastPositionSeconds > 0) {
      subtitle = 'توقفت عند ${formatPosition(progress.lastPositionSeconds)}';
    } else if (lesson.durationSeconds != null) {
      subtitle = 'المدة ${formatPosition(lesson.durationSeconds!)}';
    } else {
      subtitle = 'متاح الآن';
    }

    return ListTile(
      leading: leading,
      title: Text(
        lesson.displayTitle,
        style: unlocked ? null : TextStyle(color: theme.hintColor),
      ),
      subtitle: Text(subtitle),
      trailing: unlocked
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: progress.completed
                      ? 'إلغاء الإكمال'
                      : 'تعليم كمكتمل',
                  icon: Icon(
                    progress.completed
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                  ),
                  onPressed: () =>
                      store.setCompleted(lesson.id, !progress.completed),
                ),
                const Icon(Icons.play_circle_outline),
              ],
            )
          : const Icon(Icons.lock_clock_outlined),
      onTap: () {
        if (!unlocked) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('هذا الدرس يُفتح في ${lesson.unlockDate!.label}'),
            ),
          );
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('صفحة الدرس والمشغل في المرحلة 2'),
          ),
        );
      },
    );
  }
}

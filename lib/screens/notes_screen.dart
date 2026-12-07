import 'package:flutter/material.dart';

import '../state/app_store.dart';
import '../utils/time_format.dart';
import 'lesson_screen.dart';

/// All of the student's notes, grouped by course, newest first.
/// Tapping a note jumps back to its lesson.
class NotesScreen extends StatelessWidget {
  final AppStore store;

  const NotesScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final coursesWithNotes =
        store.courses.where((c) => store.notesForCourse(c.id).isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ملاحظاتي'),
        actions: [
          IconButton(
            tooltip: 'تصدير الملاحظات PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () {
              // TODO(V2): Arabic PDF export of all notes & highlights.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تصدير الملاحظات PDF بالعربية — قريبًا'),
                ),
              );
            },
          ),
        ],
      ),
      body: store.notes.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا ملاحظات بعد.\nدوّن ملاحظاتك أثناء الدرس وستجتمع هنا كلها.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final course in coursesWithNotes) ...[
                  Text(
                    course.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Card(
                    child: Column(
                      children: [
                        for (final note in store.notesForCourse(course.id))
                          ListTile(
                            leading:
                                Chip(label: Text(formatPosition(note.second))),
                            title: Text(note.text),
                            subtitle: Text(
                              course.lessonById(note.lessonId)?.displayTitle ??
                                  '',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => store.deleteNote(note.id),
                            ),
                            onTap: () {
                              final lesson =
                                  course.lessonById(note.lessonId);
                              if (lesson == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => LessonScreen(
                                    store: store,
                                    course: course,
                                    lesson: lesson,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
    );
  }
}

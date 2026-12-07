import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import '../utils/notes_pdf.dart';
import '../utils/time_format.dart';
import 'lesson_screen.dart';

/// All of the student's notes, grouped by course, then by lesson.
/// Tapping a note jumps back to its lesson; each lesson's notes can be
/// exported as a formatted Arabic PDF (see QUESTIONS.md Q5 — per-lesson
/// export is the live scope; course-wide export is still open).
class NotesScreen extends StatefulWidget {
  final AppStore store;

  const NotesScreen({super.key, required this.store});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  AppStore get store => widget.store;

  /// Lesson ids currently building their PDF.
  final Set<String> _exporting = {};

  Future<void> _exportLesson(Course course, Lesson lesson) async {
    final notes = store.notesForLesson(lesson.id);
    if (notes.isEmpty || _exporting.contains(lesson.id)) return;
    setState(() => _exporting.add(lesson.id));
    try {
      await exportLessonNotesPdf(
        courseTitle: course.title,
        lessonTitle: lesson.displayTitle,
        lessonId: lesson.id,
        notes: notes,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر إنشاء ملف PDF — حاول مجددًا')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting.remove(lesson.id));
    }
  }

  void _openLesson(Course course, Lesson lesson) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          store: store,
          course: course,
          lesson: lesson,
        ),
      ),
    );
  }

  Widget _noteTile(Course course, Lesson lesson, Note note) {
    return ListTile(
      leading: Chip(label: Text(formatPosition(note.second))),
      title: Text(note.text),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () => store.deleteNote(note.id),
      ),
      onTap: () => _openLesson(course, lesson),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coursesWithNotes =
        store.courses.where((c) => store.notesForCourse(c.id).isNotEmpty);

    return Scaffold(
      appBar: AppBar(title: const Text('ملاحظاتي')),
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
                        for (final lesson in course.allLessons)
                          if (store
                              .notesForLesson(lesson.id)
                              .isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      lesson.displayTitle,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'تصدير ملاحظات الدرس PDF',
                                    icon: _exporting.contains(lesson.id)
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.picture_as_pdf_outlined,
                                          ),
                                    onPressed: _exporting.contains(lesson.id)
                                        ? null
                                        : () => _exportLesson(course, lesson),
                                  ),
                                ],
                              ),
                            ),
                            for (final note
                                in store.notesForLesson(lesson.id))
                              _noteTile(course, lesson, note),
                          ],
                        // Notes whose lesson is no longer in the course
                        // (defensive; should not happen with bundled data).
                        if (store.notesForCourse(course.id).any(
                          (n) => course.lessonById(n.lessonId) == null,
                        )) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'ملاحظات أخرى',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final note in store
                              .notesForCourse(course.id)
                              .where(
                                (n) =>
                                    course.lessonById(n.lessonId) == null,
                              ))
                            ListTile(
                              leading: Chip(
                                label: Text(formatPosition(note.second)),
                              ),
                              title: Text(note.text),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => store.deleteNote(note.id),
                              ),
                            ),
                        ],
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

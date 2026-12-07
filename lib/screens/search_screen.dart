import 'package:flutter/material.dart';

import '../services/search.dart';
import '../state/app_store.dart';
import 'course_screen.dart';
import 'lesson_screen.dart';

/// Instant search across courses, lessons and notes (Phase 5), like the
/// site's search on amgadsamir.com. Results update while typing.
class SearchScreen extends StatefulWidget {
  final AppStore store;

  const SearchScreen({super.key, required this.store});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  AppStore get store => widget.store;

  final _controller = TextEditingController();
  SearchResults _results = const SearchResults();
  bool _searched = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    setState(() {
      _searched = query.trim().isNotEmpty;
      _results = searchCatalog(
        courses: store.courses,
        notes: store.notes,
        query: query,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onQueryChanged,
          decoration: const InputDecoration(
            hintText: 'ابحث في الدورات والدروس والملاحظات…',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: 'مسح البحث',
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _onQueryChanged('');
              },
            ),
        ],
      ),
      body: !_searched
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'اكتب كلمة للبحث في عناوين الدورات والدروس '
                  'وفي نص ملاحظاتك.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _results.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'لا نتائج مطابقة — جرّب كلمة أخرى.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_results.courses.isNotEmpty) ...[
                      Text('الدورات', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      for (final hit in _results.courses)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.menu_book_outlined),
                            title: Text(hit.course.title),
                            subtitle: Text(hit.course.description),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CourseScreen(
                                  store: store,
                                  course: hit.course,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    if (_results.lessons.isNotEmpty) ...[
                      Text('الدروس', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      for (final hit in _results.lessons)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.play_circle_outline),
                            title: Text(hit.lesson!.displayTitle),
                            subtitle: Text(hit.course.title),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LessonScreen(
                                  store: store,
                                  course: hit.course,
                                  lesson: hit.lesson!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    if (_results.notes.isNotEmpty) ...[
                      Text('الملاحظات', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      for (final hit in _results.notes)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.sticky_note_2_outlined),
                            title: Text(hit.note!.text),
                            subtitle: Text(
                              '${hit.course.title}'
                              '${hit.lesson == null ? '' : ' — ${hit.lesson!.displayTitle}'}',
                            ),
                            onTap: hit.lesson == null
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => LessonScreen(
                                          store: store,
                                          course: hit.course,
                                          lesson: hit.lesson!,
                                        ),
                                      ),
                                    ),
                          ),
                        ),
                    ],
                  ],
                ),
    );
  }
}

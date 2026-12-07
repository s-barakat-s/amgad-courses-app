import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(AmgadCoursesApp(store: store));
}

/// Root app (Phase 0): Arabic-first, RTL, Material 3, calm dark-blue
/// identity echoing amgadsamir.com. Phase 0 shows the bundled course
/// catalogue as a plain list; the library / course / lesson screens
/// arrive in Phases 1–2.
class AmgadCoursesApp extends StatelessWidget {
  final AppStore store;

  const AmgadCoursesApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0D3B66); // the site's deep blue
    return MaterialApp(
      title: 'دورات أمجد سمير',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
      ),
      home: _CourseListHome(store: store),
    );
  }
}

class _CourseListHome extends StatelessWidget {
  final AppStore store;

  const _CourseListHome({required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دورات الشيخ أمجد سمير')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('صفحة الدورة تأتي في المرحلة 1'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

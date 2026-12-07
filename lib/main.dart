import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'screens/lesson_screen.dart';
import 'screens/notes_screen.dart';
import 'screens/settings_screen.dart';
import 'services/notification_service.dart';
import 'state/app_store.dart';

/// Global navigator key: notification taps open the lesson from anywhere,
/// including a cold start from a tapped notification.
final _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  await notificationService.initialize();
  if (store.dailyLessonReminderEnabled ||
      store.dailyDhikrReminderEnabled) {
    await notificationService.requestPermission();
  }
  await notificationService.scheduleDailyReminders(store);
  runApp(AmgadCoursesApp(store: store));
}

/// Root app: Arabic-first, RTL, Material 3, calm dark-blue identity
/// echoing amgadsamir.com.
class AmgadCoursesApp extends StatelessWidget {
  final AppStore store;

  const AmgadCoursesApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0D3B66); // the site's deep blue
    // Rebuilds when the store notifies (dark mode / font size changes).
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'أمجد سمير',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Light theme (the app's long-standing look) + dark theme
          // (Phase 5), same deep-blue seed.
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: seed),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
          // Font-size setting (Phase 5): scales the system text size.
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final systemScale = media.textScaler.scale(1.0);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(
                  systemScale * store.textScale,
                ),
              ),
              child: child!,
            );
          },
          navigatorKey: _navigatorKey,
          home: RootShell(store: store),
        );
      },
    );
  }
}

/// Bottom-navigation shell: الرئيسية / ملاحظاتي / الإعدادات.
class RootShell extends StatefulWidget {
  final AppStore store;

  const RootShell({super.key, required this.store});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    notificationService.addListener(_openPendingLesson);
    // A tap that cold-started the app set the payload before this shell
    // existed — open it now.
    _openPendingLesson();
  }

  @override
  void dispose() {
    notificationService.removeListener(_openPendingLesson);
    super.dispose();
  }

  /// Opens the lesson of a tapped «درس اليوم» notification, if any.
  void _openPendingLesson() {
    final payload = notificationService.pendingLessonPayload;
    if (payload == null) return;
    final parts = payload.split('|');
    if (parts.length != 2) {
      notificationService.consumePendingLesson();
      return;
    }
    final course = widget.store.courseById(parts[0]);
    final lesson = course?.lessonById(parts[1]);
    if (course == null || lesson == null) {
      notificationService.consumePendingLesson();
      return;
    }
    notificationService.consumePendingLesson();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => LessonScreen(
            store: widget.store,
            course: course,
            lesson: lesson,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              HomeScreen(store: widget.store),
              NotesScreen(store: widget.store),
              SettingsScreen(store: widget.store),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'الرئيسية',
              ),
              NavigationDestination(
                icon: Icon(Icons.sticky_note_2_outlined),
                selectedIcon: Icon(Icons.sticky_note_2),
                label: 'ملاحظاتي',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'الإعدادات',
              ),
            ],
          ),
        );
      },
    );
  }
}

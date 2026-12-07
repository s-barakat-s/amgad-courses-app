import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(AmgadCoursesApp(store: store));
}

/// Root app (Phase 1): Arabic-first, RTL, Material 3, calm dark-blue
/// identity echoing amgadsamir.com.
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
      home: RootShell(store: store),
    );
  }
}

/// Bottom-navigation shell (Phase 1): الرئيسية / الإعدادات.
/// «ملاحظاتي» joins in Phase 3 with the study layer.
class RootShell extends StatefulWidget {
  final AppStore store;

  const RootShell({super.key, required this.store});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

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

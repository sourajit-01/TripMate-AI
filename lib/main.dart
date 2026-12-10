import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'explore.dart';
import 'trips.dart';
import 'profile.dart';
import 'assistant.dart';
import 'splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TripMateApp(showSplash: true, loadStartup: _loadStartup));
}

Future<List<String>> _loadStartup() async {
  // Start the independent local reads together, after the splash has a frame.
  final firebase = _initializeFirebase();
  final preferences = _loadSavedDestinations();
  await firebase;
  return preferences;
}

Future<List<String>> _loadSavedDestinations() async {
  try {
    return await SharedPreferencesAsync().getStringList('tripmate.saved') ?? [];
  } on Exception {
    // Do not block startup when this device's preference store cannot be read.
    return [];
  }
}

Future<void> _initializeFirebase() async {
  const project = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const key = String.fromEnvironment('FIREBASE_API_KEY');
  const app = String.fromEnvironment('FIREBASE_APP_ID');
  const sender = String.fromEnvironment('FIREBASE_SENDER_ID');
  try {
    if ([project, key, app, sender].every((value) => value.isNotEmpty)) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: key,
          appId: app,
          messagingSenderId: sender,
          projectId: project,
        ),
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Use the Android resources generated from google-services.json.
      await Firebase.initializeApp();
    }
  } on FirebaseException {
    // Local trip features stay available; cloud screens report unavailable.
  }
}

class TripMateApp extends StatefulWidget {
  const TripMateApp({
    super.key,
    this.initialSaved = const [],
    this.showSplash = false,
    this.loadStartup,
  });
  final List<String> initialSaved;
  final bool showSplash;
  final Future<List<String>> Function()? loadStartup;
  @override
  State<TripMateApp> createState() => _TripMateAppState();
}

class _TripMateAppState extends State<TripMateApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = widget.showSplash;

    if (_showSplash) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_finishStartup());
      });
    }
  }

  Future<void> _finishStartup() async {
    final minimumHold = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );
    final loaded = await widget.loadStartup?.call();
    await minimumHold;
    if (!mounted) return;
    setState(() {
      if (loaded != null) saved = loaded.toSet();
      _showSplash = false;
    });
  }

  int current = 0;
  String? exploreCategory;
  int exploreGeneration = 0;
  late Set<String> saved = widget.initialSaved.toSet();
  final settings = SharedPreferencesAsync();
  late final ThemeData _theme = design();

  ThemeData design() {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff3266ba),
      brightness: Brightness.dark,
      surface: const Color(0xff08152a),
      surfaceContainerLowest: const Color(0xff050e1f),
      surfaceContainerLow: const Color(0xff101f38),
      surfaceContainer: const Color(0xff152845),
      surfaceContainerHigh: const Color(0xff1a3053),
      surfaceContainerHighest: const Color(0xff213b61),
      onSurface: const Color(0xfff1f6ff),
      onSurfaceVariant: const Color(0xffbfd0e9),
      outline: const Color(0xff859bb9),
      outlineVariant: const Color(0xff304b70),
      onPrimary: const Color(0xff0c203e),
      tertiary: const Color(0xfff4ad99),
      primary: const Color(0xffa5cfff),
      primaryContainer: const Color(0xff25466f),
      onPrimaryContainer: const Color(0xffdeecff),
      secondaryContainer: const Color(0xff244873),
      onSecondaryContainer: const Color(0xffdcecfe),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: 'Inter',
    );
    TextStyle? title(TextStyle? s) =>
        s?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.6);
    return base.copyWith(
      scaffoldBackgroundColor: colors.surface,
      textTheme: base.textTheme.copyWith(
        displaySmall: title(base.textTheme.displaySmall),
        headlineLarge: title(base.textTheme.headlineLarge),
        headlineMedium: title(base.textTheme.headlineMedium),
        headlineSmall: title(base.textTheme.headlineSmall),
        titleLarge: title(base.textTheme.titleLarge),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: colors.surfaceContainerLow,
        indicatorColor: colors.secondaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  void select(int tab) => setState(() => current = tab);
  void openExplore([String? category]) => setState(() {
    current = 1;
    exploreCategory = category;
    exploreGeneration++;
  });

  void toggle(String name) {
    setState(() {
      if (!saved.add(name)) saved.remove(name);
    });
    settings.setStringList('tripmate.saved', saved.toList());
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TripMate AI',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    home: _showSplash
        ? const TripMateSplash()
        : Builder(
            builder: (context) {
              void plan([String? place]) async {
                final savedTrip = await TripsPage.createTrip(
                  context,
                  destination: place,
                );
                if (savedTrip && mounted) select(2);
              }

              return Scaffold(
                appBar: AppBar(
                  title: Row(
                    children: [
                      Icon(
                        Icons.landscape_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 9),
                      const Text('TripMate AI'),
                    ],
                  ),
                ),
                body: IndexedStack(
                  index: current,
                  children: [
                    TripHome(
                      onExplore: openExplore,
                      onCategory: openExplore,
                      onPlan: plan,
                      onAi: () => select(3),
                    ),
                    ExplorePage(
                      key: ValueKey(exploreGeneration),
                      initialCategory: exploreCategory,
                      saved: saved,
                      onToggleSave: toggle,
                      onPlan: plan,
                    ),
                    const TripsPage(),
                    const AssistantPage(),
                    const ProfilePage(),
                  ],
                ),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: current,
                  onDestinationSelected: select,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.explore_outlined),
                      label: 'Explore',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.luggage_outlined),
                      label: 'Trips',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.auto_awesome_outlined),
                      label: 'AI',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      label: 'Profile',
                    ),
                  ],
                ),
              );
            },
          ),
  );
}

class TripHome extends StatelessWidget {
  const TripHome({
    super.key,
    required this.onExplore,
    required this.onPlan,
    required this.onAi,
    required this.onCategory,
  });
  final VoidCallback onExplore, onPlan, onAi;
  final ValueChanged<String> onCategory;
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                          colors: [Color(0xff060f22), Color(0xff21486a)],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(23, 62, 23, 25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'YOUR INDIA TRAVEL COMPANION',
                          style: TextStyle(
                            color: Color(0xffd9eef7),
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Text.rich(
                          const TextSpan(
                            children: [
                              TextSpan(text: 'Explore India.\n'),
                              TextSpan(
                                text: 'Plan smarter.',
                                style: TextStyle(color: Color(0xffa6e0f3)),
                              ),
                            ],
                          ),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(color: Colors.white, height: 1.04),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Find your next getaway, build a route and keep your trip together.',
                          style: TextStyle(color: Colors.white, fontSize: 15),
                        ),
                        const SizedBox(height: 19),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xfff47826),
                            foregroundColor: const Color(0xff100d0a),
                          ),
                          onPressed: onPlan,
                          icon: const Icon(Icons.route_outlined),
                          label: const Text('Plan my trip'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Card(
              margin: EdgeInsets.zero,
              color: color.surfaceContainerLow,
              child: ListTile(
                onTap: onExplore,
                leading: Icon(Icons.search_rounded, color: color.primary),
                title: const Text('Where in India?'),
                subtitle: const Text(
                  'Find a destination or choose a trip type',
                ),
                trailing: const Icon(Icons.arrow_forward_rounded),
              ),
            ),
            const SizedBox(height: 23),
            Text(
              'Find your next adventure',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 9),
            const Text(
              'From hill towns to coastlines. Pick a place, then make the trip yours.',
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns =
                    constraints.maxWidth < 315 ||
                        MediaQuery.textScalerOf(context).scale(14) > 18
                    ? 1
                    : 2;
                const scenes = [
                  ('Hill', 'Gulmarg', 'gulmarg', 'Hills'),
                  ('Beach', 'Varkala', 'varkala-beach', 'Beach'),
                  ('Heritage', 'Hampi', 'hampi', 'Heritage'),
                  ('Pilgrimage', 'Varanasi', 'varanasi', 'Pilgrimage'),
                ];
                return GridView.count(
                  crossAxisCount: columns,
                  childAspectRatio: 1.17,
                  shrinkWrap: true,
                  crossAxisSpacing: 11,
                  mainAxisSpacing: 11,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final (label, city, slug, category) in scenes)
                      Semantics(
                        button: true,
                        label: 'Explore $category destinations',
                        child: Material(
                          color: color.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(17),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => onCategory(category),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  'assets/destinations/$slug.jpg',
                                  fit: BoxFit.cover,
                                  alignment: destinationPhotoAlignment(slug),
                                  cacheWidth: 570,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => const ColoredBox(
                                    color: Color(0xff244873),
                                  ),
                                ),
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0x16091520),
                                        Color(0xea091520),
                                      ],
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.bottomLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          label,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                color: const Color(0xfff7fcff),
                                              ),
                                        ),
                                        Text(
                                          city,
                                          style: const TextStyle(
                                            color: Color(0xffcfeaf2),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Explore destinations'),
                  onPressed: onExplore,
                  avatar: const Icon(Icons.explore_outlined),
                ),
                ActionChip(
                  label: const Text('Ask AI'),
                  onPressed: onAi,
                  avatar: const Icon(Icons.auto_awesome_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

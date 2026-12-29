import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';

import 'menu.dart';
import 'history.dart';
import 'match_screen.dart';
import 'preferences.dart';
import 'statistics_page.dart';
import 'settings.dart';

import 'package:darts_sync/darts_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DevicePreferences();
  final saved = await restore(store);
  launch(
    ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        initialProvider.overrideWithValue(saved),
      ],
      child: const Dartex(),
    ),
  );
}

final linkProvider = Provider((ref) => LinkStatus.disconnected);
final routerProvider = Provider((ref) {
  Widget screen(Section? page) => Consumer(
    builder: (context, ref, child) => Dashboard(
      section: page,
      status: switch (ref.watch(linkProvider)) {
        LinkStatus.disconnected => 'Nicht verbunden',
        LinkStatus.reconnecting => 'Verbinde erneut …',
        LinkStatus.connected => 'Verbunden',
      },
    ),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => screen(null),
        routes: [
          GoRoute(
            path: 'match',
            builder: (context, state) => const MatchScreen(),
          ),
          GoRoute(
            path: 'verlauf/:matchId',
            builder: (context, state) =>
                MatchResultPage(matchId: state.pathParameters['matchId']!),
          ),
          for (final page in Section.values)
            GoRoute(
              path: page.path,
              builder: (context, state) => switch (page) {
                Section.settings => const SettingsPage(),
                Section.history => const MatchHistoryPage(),
                Section.stats => const StatisticsPage(),
                _ => screen(page),
              },
            ),
          GoRoute(
            path: 'tv',
            builder: (context, state) => Scaffold(
              appBar: AppBar(title: const Text('TV-Verbindung')),
              body: Center(
                child: GlassCard(
                  child: GlassButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('TV koppeln'),
                        content: const Text(
                          'Die Kopplung ist noch nicht verfügbar. Später gibst du hier den Code vom Fernseher ein.',
                        ),
                        actions: [
                          TextButton(
                            autofocus: true,
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Schließen'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class Dartex extends ConsumerWidget {
  const Dartex({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arena = ref.watch(themeProvider);
    return MaterialApp.router(
      title: 'Dartex',
      debugShowCheckedModeBanner: false,
      theme: arena.theme(),
      themeAnimationCurve: Metrics.curve,
      themeAnimationDuration:
          WidgetsBinding
              .instance
              .platformDispatcher
              .accessibilityFeatures
              .disableAnimations
          ? Duration.zero
          : arena.duration,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

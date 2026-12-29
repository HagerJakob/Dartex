import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';

import 'cloud_auth.dart';
import 'tv_pairing.dart';
import 'supabase_controller_transport.dart';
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
  final cloudConfigured = await initializeSupabase();
  launch(
    ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        initialProvider.overrideWithValue(saved),
        cloudConfiguredProvider.overrideWithValue(cloudConfigured),
      ],
      child: const Dartex(),
    ),
  );
}

final linkProvider = Provider(
  (ref) => ref.watch(pairedDisplaySessionProvider).asData?.value == null
      ? LinkStatus.disconnected
      : LinkStatus.paired,
);
final routerProvider = Provider((ref) {
  Widget screen(Section? page) => Consumer(
    builder: (context, ref, child) => Dashboard(
      section: page,
      status: switch (ref.watch(linkProvider)) {
        LinkStatus.disconnected => 'Nicht verbunden',
        LinkStatus.paired => 'Gekoppelt',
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
            builder: (context, state) => const TvPairingPage(),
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
    final cloudSession = ref.watch(cloudSessionProvider);
    return cloudSession.when(
      data: (_) => _app(arena, ref),
      error: (_, _) => _app(arena, ref),
      loading: () => _app(arena, ref),
    );
  }

  Widget _app(Arena arena, WidgetRef ref) => MaterialApp.router(
    title: 'Dartex',
    debugShowCheckedModeBanner: false,
    theme: arena.theme().copyWith(
      inputDecorationTheme: arena.theme().inputDecorationTheme.copyWith(
        filled: true,
        fillColor: arena.surface.withValues(alpha: .72),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: arena.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: arena.accent, width: 2),
        ),
      ),
    ),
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

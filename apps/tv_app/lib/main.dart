import 'package:darts_design_system/darts_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'cloud_auth.dart';
import 'display_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configured = await initializeSupabase();
  launch(
    ProviderScope(
      overrides: [cloudConfiguredProvider.overrideWithValue(configured)],
      child: const Dartex(),
    ),
  );
}

final routerProvider = Provider((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TvDisplayPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class Dartex extends ConsumerWidget {
  const Dartex({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cloudSession = ref.watch(cloudSessionProvider);
    return cloudSession.when(
      data: (_) => _app(ref),
      error: (_, _) => _app(ref),
      loading: () => _app(ref),
    );
  }

  Widget _app(WidgetRef ref) {
    final arena = ref.watch(tvArenaProvider);
    final theme = arena.theme();
    return MaterialApp.router(
      title: 'Dartex TV',
      debugShowCheckedModeBanner: false,
      theme: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: arena.surface.withValues(alpha: .72),
          labelStyle: TextStyle(color: arena.textSecondary),
          hintStyle: TextStyle(color: arena.textSecondary),
          counterStyle: TextStyle(color: arena.textSecondary),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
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
      themeAnimationDuration: arena.duration,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

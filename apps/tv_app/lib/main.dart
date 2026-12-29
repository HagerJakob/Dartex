import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/welcome.dart';
import 'package:darts_sync/darts_sync.dart';

void main() => launch(const ProviderScope(child: Dartex()));
final themeProvider = Provider((ref) => const Arena(quality: Quality.eco));
final linkProvider = Provider((ref) => LinkStatus.disconnected);
final routerProvider = Provider((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Consumer(
          builder: (context, ref, child) => Welcome(
            tv: true,
            status: switch (ref.watch(linkProvider)) {
              LinkStatus.disconnected => 'Nicht verbunden',
              LinkStatus.reconnecting => 'Verbinde erneut …',
              LinkStatus.connected => 'Verbunden',
            },
          ),
        ),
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
      themeAnimationDuration: arena.duration,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

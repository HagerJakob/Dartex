import 'match_screen.dart';

import 'setup.dart';

import 'players.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/menu.dart';

enum Section {
  game(
    'spiel',
    'Neues Spiel',
    Icons.sports_score_rounded,
    'Wähle einen Spielmodus.',
  ),
  players(
    'spieler',
    'Spieler',
    Icons.people_outline_rounded,
    'Lege Spielerprofile an und wähle sie für ein Match aus.',
  ),
  tournaments(
    'turniere',
    'Turniere',
    Icons.emoji_events_outlined,
    'Hier findest du später Teilnehmer, Spielpläne und Ergebnisse deiner Turniere.',
  ),
  stats(
    'statistik',
    'Statistik',
    Icons.bar_chart_rounded,
    'Durchschnitt, Trefferverteilung, Checkouts, Verlauf und direkte Vergleiche gespeicherter Spieler.',
  ),
  history(
    'verlauf',
    'Verlauf',
    Icons.history_rounded,
    'Hier findest du abgeschlossene Matches mit Datum und Ergebnis.',
  ),
  settings(
    'einstellungen',
    'Einstellungen',
    Icons.tune_rounded,
    'Farben, Glas und Bewegung anpassen.',
  );

  const Section(this.path, this.title, this.icon, this.hint);
  final String path, title, hint;
  final IconData icon;
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.status, this.section});
  final String status;
  final Section? section;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final width = MediaQuery.sizeOf(context).width;
    final tight = width < 600;
    final gap = tight ? 12.0 : Metrics.gap;
    void open(Section page) => context.go('/${page.path}');
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.62, .48),
            radius: 1.04,
            colors: [
              Color.lerp(a.surface, a.inactivePlayer, a.glow)!,
              a.surface,
              a.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              key: ValueKey(section),
              padding: EdgeInsets.symmetric(
                horizontal: tight ? 16 : width * .032,
                vertical: 16,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (section != null)
                          IconButton(
                            tooltip: 'Hauptmenü',
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              child: Text(
                                'DARTEX',
                                style: TextStyle(
                                  color: a.textPrimary,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w900,
                                  fontSize: tight ? 24 : 34,
                                  letterSpacing: -1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: a.textPrimary,
                            minimumSize: const Size(0, Metrics.touch),
                          ),
                          icon: const Icon(Icons.cast_rounded),
                          label: const Text('TV'),
                          onPressed: () => context.go('/tv'),
                        ),
                        IconButton(
                          tooltip: 'Einstellungen',
                          constraints: const BoxConstraints(
                            minWidth: Metrics.touch,
                            minHeight: Metrics.touch,
                          ),
                          onPressed: () => open(Section.settings),
                          icon: const Icon(Icons.tune_rounded),
                        ),
                      ],
                    ),
                    SizedBox(height: gap),
                    if (section case final page?)
                      page == Section.players
                          ? const PlayerHub()
                          : page == Section.game
                          ? const GameSetup()
                          : _Detail(page: page)
                    else ...[
                      const ResumeButton(),
                      const _HeroPanel(),
                      SizedBox(height: gap * 1.2),
                      LayoutBuilder(
                        builder: (context, box) {
                          final count = box.maxWidth >= 780
                              ? 4
                              : box.maxWidth >= 300
                              ? 2
                              : 1;
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final page in Section.values.skip(1).take(4))
                                SizedBox(
                                  width:
                                      (box.maxWidth - gap * (count - 1)) /
                                      count,
                                  child: GlassTile(
                                    title: page.title,
                                    icon: page.icon,
                                    onTap: () => open(page),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      SizedBox(height: gap),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: a.textSecondary,
                            minimumSize: const Size(0, Metrics.touch),
                          ),
                          onPressed: () => context.go('/tv'),
                          icon: const Icon(Icons.tv_rounded),
                          label: Text(status),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel();
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final tight = MediaQuery.sizeOf(context).width < 600;
    final size = MediaQuery.sizeOf(context);
    final h = (size.height * (size.width < 850 ? .405 : .50)).clamp(
      240.0,
      590.0,
    );
    return GlassCard(
      inset: 0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Metrics.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(.56, 0),
                    radius: .85,
                    colors: [
                      a.accent.withValues(alpha: a.glow.clamp(0, 1)),
                      a.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) {
                  final d = (box.maxHeight * .97).clamp(
                    0.0,
                    box.maxWidth * (tight ? .8 : .54),
                  );
                  return Stack(
                    children: [
                      Positioned(
                        right: tight ? -d * .40 : box.maxWidth * .046,
                        top: (box.maxHeight - d) / 2,
                        width: d,
                        height: d,
                        child: RepaintBoundary(child: Dartboard(arena: a)),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (tight)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [a.surface, a.surface.withValues(alpha: .12)],
                    ),
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: h),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tight ? 20 : size.width * .05,
                  vertical: 26,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 26, height: 4, color: a.accent),
                        const SizedBox(width: 12),
                        Text(
                          'SPIELBEREICH',
                          style: Metrics.label.copyWith(color: a.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Game on.',
                      style: TextStyle(
                        fontSize: (size.width * .081).clamp(42.0, 116.0),
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: -2,
                        color: a.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: Size(tight ? 184 : 228, tight ? 56 : 64),
                      ),
                      onPressed: () => context.go('/spiel'),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'Neues Spiel',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.page});
  final Section page;
  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      children: [
        Icon(page.icon, size: 40),
        Text(page.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Text(page.hint),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.arena.textPrimary,
          ),
          onPressed: () => context.go('/'),
          child: const Text('Zum Hauptmenü'),
        ),
      ],
    ),
  );
}

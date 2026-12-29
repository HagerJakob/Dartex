import 'package:darts_core/match.dart';
import 'package:darts_core/statistics.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_storage/matches.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'match_screen.dart';
import 'statistics_widgets.dart';

typedef _HistoryEntry = ({StoredMatch stored, MatchLog game});

final completedMatchesProvider =
    FutureProvider.autoDispose<List<_HistoryEntry>>((ref) async {
      final matches = await (await ref.watch(matchStoreProvider.future))
          .completed();
      return [
        for (final stored in matches)
          (stored: stored, game: MatchLog.restore(stored.snapshot)),
      ];
    });

final completedMatchProvider = FutureProvider.autoDispose
    .family<_HistoryEntry?, String>((ref, id) async {
      final stored = await (await ref.watch(matchStoreProvider.future))
          .completedById(id);
      return stored == null
          ? null
          : (stored: stored, game: MatchLog.restore(stored.snapshot));
    });

class MatchHistoryPage extends ConsumerWidget {
  const MatchHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(completedMatchesProvider);
    final a = context.arena;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spielverlauf'),
        leading: IconButton(
          tooltip: 'Hauptmenü',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.home_outlined),
        ),
        actions: [
          IconButton(
            tooltip: 'Verlauf aktualisieren',
            onPressed: () => ref.invalidate(completedMatchesProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Der lokale Spielverlauf konnte nicht geladen werden.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(completedMatchesProvider),
                    child: const Text('Erneut versuchen'),
                  ),
                ],
              ),
            ),
          ),
          data: (matches) => matches.isEmpty
              ? Center(
                  child: GlassCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 42,
                          color: a.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Noch keine abgeschlossenen Matches',
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => context.go('/spiel'),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Neues Spiel'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: matches.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = matches[index];
                    final stored = entry.stored;
                    final game = entry.game;
                    final winner = game.score.winner;
                    return GlassCard(
                      inset: 14,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Metrics.radius),
                        onTap: () => context.go('/verlauf/${game.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.emoji_events_outlined,
                                color: a.warning,
                                size: 30,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      winner == null
                                          ? '${game.mode} · Ergebnis unvollständig'
                                          : '${game.players[winner].name} gewinnt',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${game.mode} · ${game.players.length} Spieler · ${_dateLabel(context, stored.finishedAt)}',
                                      style: TextStyle(
                                        color: a.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class MatchResultPage extends ConsumerWidget {
  const MatchResultPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(completedMatchProvider(matchId));
    final a = context.arena;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Match-Ergebnis'),
        actions: [
          TextButton(
            onPressed: () => context.go('/verlauf'),
            child: const Text('Verlauf'),
          ),
        ],
      ),
      body: SafeArea(
        child: result.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Das Match-Ergebnis konnte nicht geladen werden.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(completedMatchProvider(matchId)),
                    child: const Text('Erneut versuchen'),
                  ),
                ],
              ),
            ),
          ),
          data: (stored) {
            if (stored == null) {
              return Center(
                child: GlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Dieses Match wurde nicht gefunden.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => context.go('/verlauf'),
                        child: const Text('Zum Spielverlauf'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final game = stored.game;
            final score = game.score;
            final winner = score.winner;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassCard(
                        child: Column(
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              size: 54,
                              color: a.warning,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              winner == null
                                  ? 'Match abgeschlossen'
                                  : '${game.players[winner].name} gewinnt',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${game.mode} · ${_dateLabel(context, stored.stored.finishedAt)}',
                              style: TextStyle(color: a.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var index = 0; index < game.players.length; index++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GlassCard(
                            inset: 14,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: Color(
                                    game.players[index].color,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        game.players[index].name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 17,
                                        ),
                                      ),
                                      Text(
                                        'S ${score.sets[index]} · L ${score.totalLegs[index]} · Ø ${score.average(index).toStringAsFixed(1)}',
                                        style: TextStyle(
                                          color: a.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${score.points[index]}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      MatchStatisticsPanel(
                        statistics: MatchStatistics.fromMatch(game),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.go('/verlauf'),
                            icon: const Icon(Icons.history_rounded),
                            label: const Text('Spielverlauf'),
                          ),
                          FilledButton.icon(
                            onPressed: () => context.go('/spiel'),
                            icon: const Icon(Icons.replay_rounded),
                            label: const Text('Neues Spiel'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

String _dateLabel(BuildContext context, DateTime? value) {
  if (value == null) return 'Datum unbekannt';
  final local = value.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatMediumDate(local)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

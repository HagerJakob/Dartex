import 'package:darts_core/match.dart';
import 'package:darts_core/statistics.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_models/player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'match_screen.dart';
import 'players.dart';
import 'statistics_widgets.dart';

enum StatisticsPeriod {
  day('24 Stunden', Duration(hours: 24)),
  week('7 Tage', Duration(days: 7)),
  month('30 Tage', Duration(days: 30)),
  year('365 Tage', Duration(days: 365)),
  allTime('Gesamt', null);

  const StatisticsPeriod(this.label, this.duration);
  final String label;
  final Duration? duration;
  DateTime? since(DateTime now) =>
      duration == null ? null : now.subtract(duration!);
}

typedef _TimedStatistics = ({DateTime? finishedAt, MatchStatistics match});

class _StatisticsData {
  const _StatisticsData({required this.profiles, required this.matches});
  final List<Player> profiles;
  final List<_TimedStatistics> matches;
}

final _statisticsDataProvider = FutureProvider.autoDispose<_StatisticsData>((
  ref,
) async {
  final profiles = await ref.watch(rosterProvider.future);
  final store = await ref.watch(matchStoreProvider.future);
  final matches = await store.completed();
  return _StatisticsData(
    profiles: profiles,
    matches: [
      for (final stored in matches)
        (
          finishedAt: stored.finishedAt,
          match: MatchStatistics.fromMatch(MatchLog.restore(stored.snapshot)),
        ),
    ],
  );
});

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});
  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  StatisticsPeriod period = StatisticsPeriod.allTime;
  String? selectedPlayerId;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_statisticsDataProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spielstatistik'),
        leading: IconButton(
          tooltip: 'Hauptmenü',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.home_outlined),
        ),
        actions: [
          IconButton(
            tooltip: 'Statistiken aktualisieren',
            onPressed: () => ref.invalidate(_statisticsDataProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Material(
                type: MaterialType.transparency,
                child: state.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => GlassCard(
                    child: Column(
                      children: [
                        const Text(
                          'Die Statistiken konnten nicht geladen werden. Deine lokalen Matches bleiben unverändert.',
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () =>
                              ref.invalidate(_statisticsDataProvider),
                          child: const Text('Erneut versuchen'),
                        ),
                      ],
                    ),
                  ),
                  data: (data) => _buildStatistics(context, data),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatistics(BuildContext context, _StatisticsData data) {
    if (data.profiles.isEmpty) {
      return GlassCard(
        child: Column(
          children: [
            const Icon(Icons.person_add_alt_1_rounded, size: 38),
            const SizedBox(height: 10),
            Text(
              'Für die Gesamtstatistik brauchst du ein gespeichertes Spielerprofil.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => context.go('/spieler'),
              icon: const Icon(Icons.people_outline_rounded),
              label: const Text('Spielerprofile öffnen'),
            ),
          ],
        ),
      );
    }

    final selected = data.profiles.firstWhere(
      (player) => player.id == selectedPlayerId,
      orElse: () => data.profiles.first,
    );
    final now = DateTime.now().toUtc();
    final since = period.since(now);
    final entries = data.matches
        .where(
          (entry) =>
              since == null ||
              (entry.finishedAt != null && !entry.finishedAt!.isBefore(since)),
        )
        .toList();
    final matches = entries.map((entry) => entry.match).toList();
    final statistics = PlayerStatistics.fromMatches(
      id: selected.id,
      name: selected.name,
      matches: matches,
    );
    final playerMatches = [
      for (final entry in entries)
        if (entry.match.players.any((player) => player.id == selected.id))
          entry,
    ];
    final timeline =
        playerMatches.where((entry) => entry.finishedAt != null).toList()..sort(
          (first, second) => first.finishedAt!.compareTo(second.finishedAt!),
        );
    final opponents = [
      for (final player in data.profiles)
        if (player.id != selected.id)
          (
            player: player,
            matches:
                [
                  for (final entry in entries)
                    if (entry.match.players.any(
                          (matchPlayer) => matchPlayer.id == selected.id,
                        ) &&
                        entry.match.players.any(
                          (matchPlayer) => matchPlayer.id == player.id,
                        ))
                      (match: entry.match, finishedAt: entry.finishedAt),
                ]..sort((first, second) {
                  if (first.finishedAt == null) {
                    return second.finishedAt == null ? 0 : 1;
                  }
                  if (second.finishedAt == null) return -1;
                  return second.finishedAt!.compareTo(first.finishedAt!);
                }),
          ),
    ].where((entry) => entry.matches.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          inset: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PlayerProfileSelector(
                profiles: data.profiles,
                selectedId: selected.id,
                onSelected: (id) => setState(() => selectedPlayerId = id),
              ),
              const SizedBox(height: 12),
              Text(
                'ZEITRAUM',
                style: Metrics.label.copyWith(
                  color: context.arena.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 7),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in StatisticsPeriod.values) ...[
                      if (option != StatisticsPeriod.values.first)
                        const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(option.label),
                        selected: period == option,
                        onSelected: (_) => setState(() => period = option),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (statistics.matchesPlayed == 0)
          GlassCard(
            child: Text(
              period == StatisticsPeriod.allTime
                  ? 'Für ${selected.name} gibt es noch keine abgeschlossenen Matches.'
                  : 'Für ${selected.name} gibt es in den letzten ${period.label} keine abgeschlossenen Matches.',
              textAlign: TextAlign.center,
            ),
          )
        else ...[
          Text(
            '${selected.name} · ${period.label}',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = (constraints.maxWidth / 174)
                  .floor()
                  .clamp(2, 5)
                  .toInt();
              final width =
                  (constraints.maxWidth - 8 * (columns - 1)) / columns;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final metric in [
                    StatisticsMetric(
                      label: 'Matches',
                      value: '${statistics.matchesPlayed}',
                      detail:
                          '${statistics.matchesWon} Siege · ${statistics.matchWinRate.toStringAsFixed(1)}%',
                    ),
                    StatisticsMetric(
                      label: 'Legs',
                      value: '${statistics.legsWon} / ${statistics.legsPlayed}',
                    ),
                    StatisticsMetric(
                      label: 'Sätze',
                      value: '${statistics.setsWon} / ${statistics.setsPlayed}',
                    ),
                    StatisticsMetric(
                      label: '3-Dart-Average',
                      value: statistics.average3.toStringAsFixed(1),
                      detail: '${statistics.darts} Darts',
                    ),
                    StatisticsMetric(
                      label: 'Höchste Aufnahme',
                      value: '${statistics.highestVisit}',
                    ),
                    StatisticsMetric(
                      label: '100+ / 140+ / 180',
                      value:
                          '${statistics.visits100Plus} / ${statistics.visits140Plus} / ${statistics.visits180}',
                      detail: '${statistics.visits} Aufnahmen',
                    ),
                    StatisticsMetric(
                      label: 'Checkout-Quote',
                      value: statistics.checkoutOpportunities == 0
                          ? '—'
                          : '${statistics.checkoutRate.toStringAsFixed(1)}%',
                      detail:
                          '${statistics.checkoutSuccesses} / ${statistics.checkoutOpportunities} Chancen',
                    ),
                    StatisticsMetric(
                      label: 'Höchstes Checkout',
                      value: statistics.checkoutOpportunities == 0
                          ? '—'
                          : '${statistics.highestCheckout}',
                    ),
                  ])
                    SizedBox(width: width, child: metric),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          DartAverageChart(positions: statistics.dartPositions),
          if (timeline.length > 1)
            AverageTrendChart(
              values: [
                for (final entry in timeline)
                  PlayerStatistics.fromMatches(
                    id: selected.id,
                    name: selected.name,
                    matches: [entry.match],
                  ).average3,
              ],
            ),
          const SizedBox(height: 8),
          RingDistribution(
            ringCounts: statistics.ringCounts,
            darts: statistics.darts,
          ),
          const SizedBox(height: 8),
          FieldDistribution(
            fieldCounts: statistics.fieldCounts,
            ringCounts: statistics.ringCounts,
            darts: statistics.darts,
          ),
          if (opponents.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Direkter Vergleich',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final entry in opponents)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: HeadToHeadComparisonCard(
                  player: selected,
                  opponent: entry.player,
                  matches: entry.matches,
                ),
              ),
          ],
        ],
      ],
    );
  }
}

class _PlayerProfileSelector extends StatelessWidget {
  const _PlayerProfileSelector({
    required this.profiles,
    required this.selectedId,
    required this.onSelected,
  });
  final List<Player> profiles;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(Icons.group_rounded, color: context.arena.accent, size: 19),
          const SizedBox(width: 7),
          Text(
            'SPIELERPROFIL',
            style: Metrics.label.copyWith(
              color: context.arena.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
      const SizedBox(height: 9),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < profiles.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              _PlayerProfileCard(
                player: profiles[index],
                selected: profiles[index].id == selectedId,
                onTap: () => onSelected(profiles[index].id),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _PlayerProfileCard extends StatelessWidget {
  const _PlayerProfileCard({
    required this.player,
    required this.selected,
    required this.onTap,
  });
  final Player player;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final arena = context.arena;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Spielerprofil ${player.name}',
      child: SizedBox(
        width: 184,
        height: 70,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('statistics-profile-${player.id}'),
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : arena.duration,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? arena.accent.withValues(alpha: .14)
                    : arena.glass,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? arena.accent : arena.border,
                  width: selected ? 1.6 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: arena.accent.withValues(alpha: arena.glow),
                          blurRadius: 16,
                          spreadRadius: -4,
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                children: [
                  PlayerBadge(player, radius: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        if (player.nickname.isNotEmpty)
                          Text(
                            player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: arena.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.check_circle_rounded,
                      color: arena.accent,
                      size: 18,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:darts_core/statistics.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_models/player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

typedef HeadToHeadMatchRecord = ({MatchStatistics match, DateTime? finishedAt});

class StatisticsMetric extends StatelessWidget {
  const StatisticsMetric({
    super.key,
    required this.label,
    required this.value,
    this.detail,
  });
  final String label, value;
  final String? detail;

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: 12,
    child: Semantics(
      label: '$label: $value${detail == null ? '' : ', $detail'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: context.arena.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          if (detail case final text?) ...[
            const SizedBox(height: 2),
            Text(
              text,
              style: TextStyle(
                color: context.arena.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class DartAverageChart extends StatelessWidget {
  const DartAverageChart({
    super.key,
    required this.positions,
    this.title = 'Average nach Dart',
  });
  final List<DartPositionStatistics> positions;
  final String title;

  @override
  Widget build(BuildContext context) {
    final maximum = positions.fold<double>(
      1,
      (value, position) => position.average > value ? position.average : value,
    );
    final labels = ['1. Dart', '2. Dart', '3. Dart'];
    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var index = 0; index < 3; index++)
                  Expanded(
                    child: Semantics(
                      label:
                          '${labels[index]} Average ${positions[index].average.toStringAsFixed(1)} bei ${positions[index].darts} Darts',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(positions[index].average.toStringAsFixed(1)),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 70,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height:
                                      (70 * positions[index].average / maximum)
                                          .clamp(2.0, 70.0),
                                  width: 42,
                                  decoration: BoxDecoration(
                                    color: context.arena.accent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(labels[index]),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AverageTrendChart extends StatelessWidget {
  const AverageTrendChart({super.key, required this.values});
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final shown = values.length > 12
        ? values.sublist(values.length - 12)
        : values;
    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Average-Verlauf · letzte ${shown.length} Matches'),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: Semantics(
              label:
                  'Average-Verlauf: ${shown.map((value) => value.toStringAsFixed(1)).join(', ')}',
              child: CustomPaint(
                painter: _TrendPainter(shown, context.arena.accent),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FieldDistribution extends StatelessWidget {
  const FieldDistribution({
    super.key,
    required this.fieldCounts,
    required this.ringCounts,
    required this.darts,
  });
  final List<int> fieldCounts, ringCounts;
  final int darts;

  @override
  Widget build(BuildContext context) {
    final arena = context.arena;
    final highest = fieldCounts.fold<int>(
      ringCounts[4] > ringCounts[5] ? ringCounts[4] : ringCounts[5],
      (value, count) => count > value ? count : value,
    );
    final board = Semantics(
      label: _heatmapLabel(),
      image: true,
      child: CustomPaint(
        painter: _FieldHeatmapPainter(
          arena: arena,
          fieldCounts: fieldCounts,
          ringCounts: ringCounts,
        ),
        child: const SizedBox.expand(),
      ),
    );

    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Feld-Heatmap', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Je häufiger ein Feld getroffen wird, desto stärker wird es hervorgehoben.',
            style: TextStyle(color: arena.textSecondary),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final boardSize = math.min(
                300.0,
                constraints.maxWidth < 430
                    ? constraints.maxWidth
                    : constraints.maxWidth * .42,
              );
              final heatmap = SizedBox.square(
                dimension: boardSize,
                child: board,
              );
              final distribution = Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final field in statisticFields)
                    _FieldCount(
                      label: field == 0
                          ? 'Miss'
                          : field == 25
                          ? 'Bull'
                          : '$field',
                      count: fieldCounts[statisticFields.indexOf(field)],
                      percent: _percentage(
                        fieldCounts[statisticFields.indexOf(field)],
                        darts,
                      ),
                      intensity: highest == 0
                          ? 0
                          : fieldCounts[statisticFields.indexOf(field)] /
                                highest,
                    ),
                ],
              );

              if (constraints.maxWidth >= 620) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    heatmap,
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HeatLegend(),
                          const SizedBox(height: 12),
                          distribution,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Center(child: heatmap),
                  const SizedBox(height: 12),
                  _HeatLegend(),
                  const SizedBox(height: 10),
                  distribution,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _heatmapLabel() {
    final values = [
      for (final field in statisticFields)
        '${field == 0
            ? 'Miss'
            : field == 25
            ? 'Bull'
            : field}: ${fieldCounts[statisticFields.indexOf(field)]}',
    ];
    return 'Dartscheibe nach Trefferhäufigkeit. ${values.join(', ')}';
  }
}

class RingDistribution extends StatelessWidget {
  const RingDistribution({
    super.key,
    required this.ringCounts,
    required this.darts,
  });
  final List<int> ringCounts;
  final int darts;
  static const labels = [
    'Miss',
    'Single',
    'Double',
    'Triple',
    'Bull',
    'Bullseye',
  ];

  @override
  Widget build(BuildContext context) {
    final arena = context.arena;
    final scheme = Theme.of(context).colorScheme;
    final colors = [
      arena.inactivePlayer,
      scheme.primary,
      scheme.tertiary,
      scheme.secondary,
      arena.warning,
      arena.success,
    ];
    final chartSize = MediaQuery.sizeOf(context).width < 480 ? 148.0 : 176.0;
    final chart = SizedBox.square(
      dimension: chartSize,
      child: Semantics(
        label: _chartLabel(),
        image: true,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              painter: _DonutPainter(
                counts: ringCounts,
                colors: colors,
                track: arena.border,
              ),
              child: const SizedBox.expand(),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$darts',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                Text(
                  'Darts',
                  style: TextStyle(color: arena.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final legend = Column(
      children: [
        for (var index = 0; index < labels.length; index++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: colors[index],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(child: Text(labels[index])),
                Text(
                  '${_percentage(ringCounts[index], darts).toStringAsFixed(1)}%',
                  style: TextStyle(color: arena.textSecondary),
                ),
                const SizedBox(width: 7),
                SizedBox(
                  width: 26,
                  child: Text(
                    '${ringCounts[index]}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Trefferverteilung',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 380
                ? Column(children: [chart, const SizedBox(height: 12), legend])
                : Row(
                    children: [
                      chart,
                      const SizedBox(width: 12),
                      Expanded(child: legend),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  String _chartLabel() =>
      'Trefferverteilung: ${[for (var index = 0; index < labels.length; index++) '${labels[index]} ${_percentage(ringCounts[index], darts).toStringAsFixed(1)} Prozent'].join(', ')}';
}

class _FieldCount extends StatelessWidget {
  const _FieldCount({
    required this.label,
    required this.count,
    required this.percent,
    required this.intensity,
  });
  final String label;
  final int count;
  final double percent, intensity;

  @override
  Widget build(BuildContext context) => Container(
    width: 78,
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
    decoration: BoxDecoration(
      color: Color.lerp(
        context.arena.glass,
        context.arena.accent,
        intensity * .18,
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: Color.lerp(
          context.arena.border,
          context.arena.accent,
          intensity * .8,
        )!,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(
          '$count · ${percent.toStringAsFixed(1)}%',
          style: TextStyle(color: context.arena.textSecondary, fontSize: 10),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: intensity,
            minHeight: 3,
            backgroundColor: context.arena.border,
            color: context.arena.accent,
          ),
        ),
      ],
    ),
  );
}

class _HeatLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text('Weniger', style: TextStyle(color: context.arena.textSecondary)),
      const SizedBox(width: 8),
      Expanded(
        child: Container(
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              colors: [context.arena.board.singleA, context.arena.accent],
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text('Häufig', style: TextStyle(color: context.arena.textSecondary)),
    ],
  );
}

class MatchStatisticsPanel extends StatelessWidget {
  const MatchStatisticsPanel({super.key, required this.statistics});
  final MatchStatistics statistics;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Spielstatistik',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 8),
      for (final player in statistics.players) ...[
        GlassCard(
          inset: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                player.name,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatisticsMetric(
                    label: '3-Dart-Average',
                    value: player.average3.toStringAsFixed(1),
                  ),
                  for (var position = 0; position < 3; position++)
                    StatisticsMetric(
                      label: '${position + 1}. Dart',
                      value: player.dartPositions[position].average
                          .toStringAsFixed(1),
                    ),
                  StatisticsMetric(
                    label: '100+ / 140+ / 180',
                    value:
                        '${player.visits100Plus} / ${player.visits140Plus} / ${player.visits180}',
                  ),
                  StatisticsMetric(
                    label: 'Höchste Aufnahme',
                    value: '${player.highestVisit}',
                  ),
                  StatisticsMetric(
                    label: 'Checkout',
                    value:
                        '${player.checkoutSuccesses} / ${player.checkoutOpportunities}',
                    detail: player.checkoutOpportunities == 0
                        ? 'Keine Checkout-Chance'
                        : '${player.checkoutRate.toStringAsFixed(1)}%',
                  ),
                  StatisticsMetric(
                    label: 'Höchstes Checkout',
                    value: player.checkoutOpportunities == 0
                        ? '—'
                        : '${player.highestCheckout}',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DartAverageChart(
                positions: player.dartPositions,
                title: 'Average je Dartposition',
              ),
              const SizedBox(height: 8),
              RingDistribution(
                ringCounts: player.ringCounts,
                darts: player.darts,
              ),
              const SizedBox(height: 8),
              FieldDistribution(
                fieldCounts: player.fieldCounts,
                ringCounts: player.ringCounts,
                darts: player.darts,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );
}

class HeadToHeadComparisonCard extends StatelessWidget {
  const HeadToHeadComparisonCard({
    super.key,
    required this.player,
    required this.opponent,
    required this.matches,
  });
  final Player player, opponent;
  final List<HeadToHeadMatchRecord> matches;

  @override
  Widget build(BuildContext context) {
    final arena = context.arena;
    final headToHead = HeadToHeadStatistics(
      playerId: player.id,
      opponentId: opponent.id,
      matches: [for (final entry in matches) entry.match],
    );
    final playerStats = PlayerStatistics.fromMatches(
      id: player.id,
      name: player.name,
      matches: headToHead.matches,
    );
    final opponentStats = PlayerStatistics.fromMatches(
      id: opponent.id,
      name: opponent.name,
      matches: headToHead.matches,
    );

    return GlassCard(
      inset: 0,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey('head-to-head-${player.id}-${opponent.id}'),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          leading: _H2HAvatar(player),
          title: Text(
            '${player.name}  vs  ${opponent.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            '${headToHead.matches.length} ${headToHead.matches.length == 1 ? 'Match' : 'Matches'} · '
            '${headToHead.matchesWon}–${headToHead.matchesLost} Siege · '
            '${headToHead.legsWon}–${headToHead.opponentLegsWon} Legs · '
            '${playerStats.setsWon}–${opponentStats.setsWon} Sätze',
            style: TextStyle(color: arena.textSecondary),
          ),
          children: [
            _H2HMetric(
              label: 'Matchsiege',
              playerValue: '${headToHead.matchesWon}',
              opponentValue: '${headToHead.matchesLost}',
              playerRatio: _ratio(
                headToHead.matchesWon,
                headToHead.matchesLost,
              ),
              playerColor: arena.accent,
              opponentColor: arena.inactivePlayer,
            ),
            _H2HMetric(
              label: 'Gewonnene Legs',
              playerValue: '${headToHead.legsWon}',
              opponentValue: '${headToHead.opponentLegsWon}',
              playerRatio: _ratio(
                headToHead.legsWon,
                headToHead.opponentLegsWon,
              ),
              playerColor: arena.accent,
              opponentColor: arena.inactivePlayer,
            ),
            _H2HMetric(
              label: '3-Dart-Average',
              playerValue: playerStats.average3.toStringAsFixed(1),
              opponentValue: opponentStats.average3.toStringAsFixed(1),
              playerRatio: _ratio(playerStats.average3, opponentStats.average3),
              playerColor: arena.accent,
              opponentColor: arena.inactivePlayer,
            ),
            for (var position = 0; position < 3; position++)
              _H2HMetric(
                label: '${position + 1}. Dart Average',
                playerValue: playerStats.dartPositions[position].average
                    .toStringAsFixed(1),
                opponentValue: opponentStats.dartPositions[position].average
                    .toStringAsFixed(1),
                playerRatio: _ratio(
                  playerStats.dartPositions[position].average,
                  opponentStats.dartPositions[position].average,
                ),
                playerColor: arena.accent,
                opponentColor: arena.inactivePlayer,
              ),
            _H2HMetric(
              label: 'Checkout-Quote',
              playerValue: _checkoutLabel(playerStats),
              opponentValue: _checkoutLabel(opponentStats),
              playerRatio:
                  playerStats.checkoutOpportunities == 0 &&
                      opponentStats.checkoutOpportunities == 0
                  ? null
                  : _ratio(
                      playerStats.checkoutRate,
                      opponentStats.checkoutRate,
                    ),
              playerColor: arena.accent,
              opponentColor: arena.inactivePlayer,
            ),
            const SizedBox(height: 12),
            _H2HSectionTitle(
              title: 'Scoring',
              subtitle: 'Aufnahmen im direkten Vergleich',
            ),
            const SizedBox(height: 7),
            _H2HNumberPair(
              leftValue:
                  '${playerStats.visits100Plus} / ${playerStats.visits140Plus} / ${playerStats.visits180}',
              rightValue:
                  '${opponentStats.visits100Plus} / ${opponentStats.visits140Plus} / ${opponentStats.visits180}',
              caption: '100+ / 140+ / 180',
            ),
            _H2HNumberPair(
              leftValue: playerStats.highestVisit == 0
                  ? '—'
                  : '${playerStats.highestVisit}',
              rightValue: opponentStats.highestVisit == 0
                  ? '—'
                  : '${opponentStats.highestVisit}',
              caption: 'Höchste Aufnahme',
            ),
            _H2HNumberPair(
              leftValue: playerStats.highestCheckout == 0
                  ? '—'
                  : '${playerStats.highestCheckout}',
              rightValue: opponentStats.highestCheckout == 0
                  ? '—'
                  : '${opponentStats.highestCheckout}',
              caption: 'Höchstes Checkout',
            ),
            if (matches.isNotEmpty) ...[
              const SizedBox(height: 14),
              _H2HSectionTitle(
                title: 'Letzte Begegnungen',
                subtitle: 'Bis zu fünf abgeschlossene Matches',
              ),
              const SizedBox(height: 7),
              for (final entry in matches.take(5))
                _H2HMatchRow(
                  playerId: player.id,
                  opponentId: opponent.id,
                  entry: entry,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _H2HAvatar extends StatelessWidget {
  const _H2HAvatar(this.player);
  final Player player;

  @override
  Widget build(BuildContext context) {
    final color = Color(player.color);
    return CircleAvatar(
      radius: 19,
      backgroundColor: color,
      foregroundColor: ink(color, context.arena.textPrimary),
      child: Text(
        player.name.isEmpty ? '?' : player.name.substring(0, 1).toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _H2HMetric extends StatelessWidget {
  const _H2HMetric({
    required this.label,
    required this.playerValue,
    required this.opponentValue,
    required this.playerRatio,
    required this.playerColor,
    required this.opponentColor,
  });
  final String label, playerValue, opponentValue;
  final double? playerRatio;
  final Color playerColor, opponentColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 3),
        Row(
          children: [
            Expanded(
              child: Text(
                playerValue,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              opponentValue,
              style: const TextStyle(fontWeight: FontWeight.w800),
              textAlign: TextAlign.end,
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: playerRatio == null
                      ? context.arena.border
                      : opponentColor.withValues(alpha: .6),
                ),
                if (playerRatio case final ratio?)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ratio.clamp(0, 1),
                      child: ColoredBox(color: playerColor),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _H2HNumberPair extends StatelessWidget {
  const _H2HNumberPair({
    required this.leftValue,
    required this.rightValue,
    required this.caption,
  });
  final String leftValue, rightValue, caption;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            leftValue,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        Column(
          children: [
            Text(
              caption,
              style: TextStyle(
                color: context.arena.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
        Expanded(
          child: Text(
            rightValue,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class _H2HSectionTitle extends StatelessWidget {
  const _H2HSectionTitle({required this.title, required this.subtitle});
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w900),
      ),
      Text(
        subtitle,
        style: TextStyle(color: context.arena.textSecondary, fontSize: 11),
      ),
    ],
  );
}

class _H2HMatchRow extends StatelessWidget {
  const _H2HMatchRow({
    required this.playerId,
    required this.opponentId,
    required this.entry,
  });
  final String playerId, opponentId;
  final HeadToHeadMatchRecord entry;

  @override
  Widget build(BuildContext context) {
    final mine = entry.match.players.singleWhere(
      (player) => player.id == playerId,
    );
    final other = entry.match.players.singleWhere(
      (player) => player.id == opponentId,
    );
    final winners = entry.match.players.where((player) => player.won);
    final winner = winners.isEmpty ? 'Kein Sieger' : winners.first.name;
    final local = entry.finishedAt?.toLocal();
    final date = local == null
        ? 'Datum unbekannt'
        : MaterialLocalizations.of(context).formatShortDate(local);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: context.arena.glass,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.arena.border),
        ),
        child: Row(
          children: [
            Icon(Icons.sports_score_rounded, color: context.arena.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$date · ${entry.match.mode}',
                    style: TextStyle(
                      color: context.arena.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    '$winner gewinnt · ${mine.setsWon}–${other.setsWon} Sätze · '
                    '${mine.legsWon}–${other.legsWon} Legs',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${mine.average3.toStringAsFixed(1)}–${other.average3.toStringAsFixed(1)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

String _checkoutLabel(PlayerStatistics statistics) =>
    statistics.checkoutOpportunities == 0
    ? '—'
    : '${statistics.checkoutRate.toStringAsFixed(1)}%';

double? _ratio(num left, num right) {
  final total = left + right;
  return total <= 0 ? null : left / total;
}

double _percentage(int count, int total) =>
    total == 0 ? 0 : count * 100 / total;

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.counts,
    required this.colors,
    required this.track,
  });
  final List<int> counts;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .39;
    const stroke = 22.0;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);
    final total = counts.fold<int>(0, (sum, count) => sum + count);
    if (total == 0) return;

    var start = -math.pi / 2;
    for (var index = 0; index < counts.length; index++) {
      if (counts[index] == 0) continue;
      final sweep = math.pi * 2 * counts[index] / total;
      final gap = math.min(.045, sweep / 5);
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..color = colors[index]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      !listEquals(oldDelegate.counts, counts) ||
      !listEquals(oldDelegate.colors, colors) ||
      oldDelegate.track != track;
}

class _FieldHeatmapPainter extends CustomPainter {
  const _FieldHeatmapPainter({
    required this.arena,
    required this.fieldCounts,
    required this.ringCounts,
  });
  final Arena arena;
  final List<int> fieldCounts, ringCounts;
  static const _numbers = [
    20,
    1,
    18,
    4,
    13,
    6,
    10,
    15,
    2,
    17,
    3,
    19,
    7,
    16,
    8,
    11,
    14,
    9,
    12,
    5,
  ];

  int _fieldCount(int field) => fieldCounts[statisticFields.indexOf(field)];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .46;
    final boardRadius = radius * .815;
    const step = math.pi / 10;
    final maximum = [
      ...fieldCounts.skip(1).take(20),
      ringCounts[4],
      ringCounts[5],
    ].fold<int>(0, (value, count) => count > value ? count : value);
    final fill = Paint()..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, Paint()..color = arena.surface);

    Color heat(Color base, int count) {
      if (maximum == 0 || count == 0) return base;
      return Color.lerp(base, arena.accent, .12 + .68 * count / maximum)!;
    }

    for (var index = 0; index < _numbers.length; index++) {
      final field = _numbers[index];
      final count = _fieldCount(field);
      final start = index * step - math.pi / 2 - step / 2;
      fill
        ..style = PaintingStyle.fill
        ..color = heat(
          index.isEven ? arena.board.singleA : arena.board.singleB,
          count,
        );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: boardRadius),
        start,
        step,
        true,
        fill,
      );
      for (final (ring, isDouble) in [(103, false), (166, true)]) {
        fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = boardRadius * 8 / 170
          ..color = heat(
            isDouble
                ? (index.isEven ? arena.board.doubleA : arena.board.doubleB)
                : (index.isEven ? arena.board.tripleA : arena.board.tripleB),
            count,
          );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: boardRadius * ring / 170),
          start,
          step,
          false,
          fill,
        );
      }

      final number = TextPainter(
        text: TextSpan(
          text: '${_numbers[index]}',
          style: TextStyle(
            color: arena.textPrimary,
            fontSize: radius * .095,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final theta = index * step - math.pi / 2;
      number.paint(
        canvas,
        center +
            Offset.fromDirection(theta, radius * .93) -
            Offset(number.width / 2, number.height / 2),
      );
      number.dispose();
    }

    final wires = Paint()
      ..color = arena.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.6, radius * .004);
    for (var index = 0; index < _numbers.length; index++) {
      final theta = (index + .5) * step - math.pi / 2;
      canvas.drawLine(
        center + Offset.fromDirection(theta, boardRadius * .093),
        center + Offset.fromDirection(theta, boardRadius),
        wires,
      );
    }
    fill
      ..style = PaintingStyle.fill
      ..color = heat(arena.board.singleBull, ringCounts[4]);
    canvas.drawCircle(center, boardRadius * 15.9 / 170, fill);
    fill.color = heat(arena.board.bullseye, ringCounts[5]);
    canvas.drawCircle(center, boardRadius * 6.35 / 170, fill);
    wires
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.6, radius * .004);
    for (final ring in [6.35, 15.9, 99.0, 107.0, 162.0, 170.0]) {
      canvas.drawCircle(center, boardRadius * ring / 170, wires);
    }
    canvas.drawCircle(center, radius * .989, wires);
  }

  @override
  bool shouldRepaint(_FieldHeatmapPainter oldDelegate) =>
      oldDelegate.arena != arena ||
      !listEquals(oldDelegate.fieldCounts, fieldCounts) ||
      !listEquals(oldDelegate.ringCounts, ringCounts);
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maximum = values.fold<double>(
      1,
      (value, point) => point > value ? point : value,
    );
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = size.height - (size.height * values[index] / maximum);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = size.height - (size.height * values[index] / maximum);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

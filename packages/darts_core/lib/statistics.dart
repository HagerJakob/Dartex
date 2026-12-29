import 'match.dart';

const statisticFields = [
  0,
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15,
  16,
  17,
  18,
  19,
  20,
  25,
];

class DartPositionStatistics {
  const DartPositionStatistics({required this.darts, required this.points});
  final int darts, points;
  double get average => darts == 0 ? 0 : points / darts;
}

class MatchStatistics {
  const MatchStatistics({
    required this.id,
    required this.mode,
    required this.players,
    required this.legsPlayed,
    required this.setsPlayed,
  });

  factory MatchStatistics.fromMatch(MatchLog game) {
    final score = game.score;
    final count = game.players.length;
    final dartCounts = List.generate(3, (_) => List.filled(count, 0));
    final dartPoints = List.generate(3, (_) => List.filled(count, 0));
    final fieldCounts = List.generate(
      count,
      (_) => List.filled(statisticFields.length, 0),
    );
    final ringCounts = List.generate(count, (_) => List.filled(6, 0));
    final visitTotals = List.generate(count, (_) => <int, int>{});
    final checkoutVisits = List.generate(count, (_) => <int, int>{});
    final successfulVisits = List.generate(count, (_) => <int>{});

    for (final dart in score.throwResults) {
      final player = dart.playerIndex;
      final position = dart.position - 1;
      dartCounts[position][player]++;
      dartPoints[position][player] += dart.points;
      fieldCounts[player][_fieldIndex(dart.hit.field)]++;
      ringCounts[player][_ringIndex(dart.hit)]++;
      visitTotals[player].update(
        dart.visit,
        (total) => total + dart.points,
        ifAbsent: () => dart.points,
      );
      if (dart.checkoutValue case final value?) {
        checkoutVisits[player].putIfAbsent(dart.visit, () => value);
      }
      if (dart.wonLeg) successfulVisits[player].add(dart.visit);
    }

    return MatchStatistics(
      id: game.id,
      mode: game.mode,
      legsPlayed: score.totalLegs.fold(0, (total, value) => total + value),
      setsPlayed: score.sets.fold(0, (total, value) => total + value),
      players: List.unmodifiable([
        for (var player = 0; player < count; player++)
          PlayerMatchStatistics(
            id: game.players[player].id,
            name: game.players[player].name,
            won: score.winner == player,
            legsWon: score.totalLegs[player],
            setsWon: score.sets[player],
            dartPositions: List.unmodifiable([
              for (var position = 0; position < 3; position++)
                DartPositionStatistics(
                  darts: dartCounts[position][player],
                  points: dartPoints[position][player],
                ),
            ]),
            fieldCounts: List.unmodifiable(fieldCounts[player]),
            ringCounts: List.unmodifiable(ringCounts[player]),
            visits: visitTotals[player].length,
            visits100Plus: visitTotals[player].values
                .where((points) => points >= 100)
                .length,
            visits140Plus: visitTotals[player].values
                .where((points) => points >= 140)
                .length,
            visits180: visitTotals[player].values
                .where((points) => points == 180)
                .length,
            highestVisit: visitTotals[player].values.fold<int>(
              0,
              (highest, points) => points > highest ? points : highest,
            ),
            checkoutOpportunities: checkoutVisits[player].length,
            checkoutSuccesses: successfulVisits[player]
                .where(checkoutVisits[player].containsKey)
                .length,
            highestCheckout: successfulVisits[player]
                .where(checkoutVisits[player].containsKey)
                .fold<int>(0, (highest, visit) {
                  final checkout = checkoutVisits[player][visit]!;
                  return checkout > highest ? checkout : highest;
                }),
          ),
      ]),
    );
  }

  final String id, mode;
  final List<PlayerMatchStatistics> players;
  final int legsPlayed, setsPlayed;
}

class PlayerMatchStatistics {
  const PlayerMatchStatistics({
    required this.id,
    required this.name,
    required this.won,
    required this.legsWon,
    required this.setsWon,
    required this.dartPositions,
    required this.fieldCounts,
    required this.ringCounts,
    required this.visits,
    required this.visits100Plus,
    required this.visits140Plus,
    required this.visits180,
    required this.highestVisit,
    required this.checkoutOpportunities,
    required this.checkoutSuccesses,
    required this.highestCheckout,
  });

  final String id, name;
  final bool won;
  final int legsWon, setsWon;
  final List<DartPositionStatistics> dartPositions;
  final List<int> fieldCounts, ringCounts;
  final int visits, visits100Plus, visits140Plus, visits180, highestVisit;
  final int checkoutOpportunities, checkoutSuccesses, highestCheckout;
  int get darts => dartPositions.fold(0, (total, dart) => total + dart.darts);
  int get points => dartPositions.fold(0, (total, dart) => total + dart.points);
  double get average3 => darts == 0 ? 0 : points * 3 / darts;
  double get checkoutRate => checkoutOpportunities == 0
      ? 0
      : checkoutSuccesses * 100 / checkoutOpportunities;
  int fieldCount(int field) => fieldCounts[_fieldIndex(field)];
  double fieldPercent(int field) =>
      darts == 0 ? 0 : fieldCount(field) * 100 / darts;
  double ringPercent(int index) =>
      darts == 0 ? 0 : ringCounts[index] * 100 / darts;
}

class PlayerStatistics {
  const PlayerStatistics({
    required this.id,
    required this.name,
    required this.matchesPlayed,
    required this.matchesWon,
    required this.legsPlayed,
    required this.legsWon,
    required this.setsPlayed,
    required this.setsWon,
    required this.dartPositions,
    required this.fieldCounts,
    required this.ringCounts,
    required this.visits,
    required this.visits100Plus,
    required this.visits140Plus,
    required this.visits180,
    required this.highestVisit,
    required this.checkoutOpportunities,
    required this.checkoutSuccesses,
    required this.highestCheckout,
  });

  factory PlayerStatistics.fromMatches({
    required String id,
    required String name,
    required Iterable<MatchStatistics> matches,
  }) {
    final played = [
      for (final match in matches)
        for (final player in match.players)
          if (player.id == id) (match: match, player: player),
    ];
    int total(int Function(PlayerMatchStatistics player) select) =>
        played.fold(0, (sum, entry) => sum + select(entry.player));
    final positions = [
      for (var position = 0; position < 3; position++)
        DartPositionStatistics(
          darts: total((player) => player.dartPositions[position].darts),
          points: total((player) => player.dartPositions[position].points),
        ),
    ];
    return PlayerStatistics(
      id: id,
      name: name,
      matchesPlayed: played.length,
      matchesWon: played.where((entry) => entry.player.won).length,
      legsPlayed: played.fold(0, (sum, entry) => sum + entry.match.legsPlayed),
      legsWon: total((player) => player.legsWon),
      setsPlayed: played.fold(0, (sum, entry) => sum + entry.match.setsPlayed),
      setsWon: total((player) => player.setsWon),
      dartPositions: List.unmodifiable(positions),
      fieldCounts: List.unmodifiable([
        for (var field = 0; field < statisticFields.length; field++)
          total((player) => player.fieldCounts[field]),
      ]),
      ringCounts: List.unmodifiable([
        for (var ring = 0; ring < 6; ring++)
          total((player) => player.ringCounts[ring]),
      ]),
      visits: total((player) => player.visits),
      visits100Plus: total((player) => player.visits100Plus),
      visits140Plus: total((player) => player.visits140Plus),
      visits180: total((player) => player.visits180),
      highestVisit: played.fold(
        0,
        (highest, entry) => entry.player.highestVisit > highest
            ? entry.player.highestVisit
            : highest,
      ),
      checkoutOpportunities: total((player) => player.checkoutOpportunities),
      checkoutSuccesses: total((player) => player.checkoutSuccesses),
      highestCheckout: played.fold(
        0,
        (highest, entry) => entry.player.highestCheckout > highest
            ? entry.player.highestCheckout
            : highest,
      ),
    );
  }

  final String id, name;
  final int matchesPlayed, matchesWon, legsPlayed, legsWon, setsPlayed, setsWon;
  final List<DartPositionStatistics> dartPositions;
  final List<int> fieldCounts, ringCounts;
  final int visits, visits100Plus, visits140Plus, visits180, highestVisit;
  final int checkoutOpportunities, checkoutSuccesses, highestCheckout;
  int get darts => dartPositions.fold(0, (total, dart) => total + dart.darts);
  int get points => dartPositions.fold(0, (total, dart) => total + dart.points);
  double get average3 => darts == 0 ? 0 : points * 3 / darts;
  double get matchWinRate =>
      matchesPlayed == 0 ? 0 : matchesWon * 100 / matchesPlayed;
  double get checkoutRate => checkoutOpportunities == 0
      ? 0
      : checkoutSuccesses * 100 / checkoutOpportunities;
  int fieldCount(int field) => fieldCounts[_fieldIndex(field)];
  double fieldPercent(int field) =>
      darts == 0 ? 0 : fieldCount(field) * 100 / darts;
  double ringPercent(int index) =>
      darts == 0 ? 0 : ringCounts[index] * 100 / darts;
}

class HeadToHeadStatistics {
  HeadToHeadStatistics({
    required this.playerId,
    required this.opponentId,
    required Iterable<MatchStatistics> matches,
  }) : matches = List.unmodifiable([
         for (final match in matches)
           if (match.players.any((player) => player.id == playerId) &&
               match.players.any((player) => player.id == opponentId))
             match,
       ]);

  final String playerId, opponentId;
  final List<MatchStatistics> matches;
  int get matchesWon => matches.where((match) => _player(match).won).length;
  int get matchesLost => matches.length - matchesWon;
  int get legsWon =>
      matches.fold(0, (total, match) => total + _player(match).legsWon);
  int get opponentLegsWon =>
      matches.fold(0, (total, match) => total + _opponent(match).legsWon);
  PlayerMatchStatistics _player(MatchStatistics match) =>
      match.players.singleWhere((player) => player.id == playerId);
  PlayerMatchStatistics _opponent(MatchStatistics match) =>
      match.players.singleWhere((player) => player.id == opponentId);
}

int _fieldIndex(int field) {
  if (field == 25) return statisticFields.length - 1;
  if (field < 0 || field > 20) {
    throw RangeError.range(field, 0, 25, 'field');
  }
  return field;
}

int _ringIndex(Hit hit) {
  if (hit.field == 0) return 0;
  if (hit.field == 25) return hit.factor == 2 ? 5 : 4;
  return hit.factor;
}

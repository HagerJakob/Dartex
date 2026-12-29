import 'package:darts_core/match.dart';
import 'package:darts_core/statistics.dart';
import 'package:darts_models/player.dart';
import 'package:flutter_test/flutter_test.dart';

const _first = Player(id: 'first', name: 'First', color: 1);
const _second = Player(id: 'second', name: 'Second', color: 2);

MatchLog _start({String mode = '301', List<Player> players = const [_first]}) =>
    MatchLog(id: 'statistics', mode: mode, players: players);

void main() {
  test('per-dart averages and field percentages include misses as darts', () {
    final game = _start().add(Hit(20, 3)).add(Hit(20)).add(Hit(20, 2));
    final player = MatchStatistics.fromMatch(game).players.single;

    expect(player.dartPositions.map((dart) => dart.average), [60, 20, 40]);
    expect(player.average3, 120);
    expect(player.fieldPercent(20), 100);
    expect(player.ringPercent(1), closeTo(100 / 3, .01));
    expect(player.ringPercent(2), closeTo(100 / 3, .01));
    expect(player.ringPercent(3), closeTo(100 / 3, .01));
  });

  test('a bust removes that visit from dart-position points and averages', () {
    final game = _start()
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(20, 3));
    final player = MatchStatistics.fromMatch(game).players.single;

    expect(player.points, game.score.scored.single);
    expect(player.dartPositions.map((dart) => dart.points), [60, 60, 60]);
    expect(player.dartPositions.map((dart) => dart.darts), [2, 2, 1]);
    expect(player.visits, 2);
    expect(player.highestVisit, 180);
  });

  test('checkout is one chance per visit and credits successful finishes', () {
    final game = _start()
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(20, 3))
        .add(Hit(11))
        .add(Hit(25, 2));
    final player = MatchStatistics.fromMatch(game).players.single;

    expect(player.checkoutOpportunities, 1);
    expect(player.checkoutSuccesses, 1);
    expect(player.highestCheckout, 121);
    expect(player.checkoutRate, 100);
  });

  test('Cricket points are attributed to the darts that scored them', () {
    final game = _start(
      mode: 'Cricket',
      players: const [_first, _second],
    ).add(Hit(20, 3)).add(Hit(20, 3)).add(Hit(20, 3));
    final player = MatchStatistics.fromMatch(game).players.first;

    expect(player.dartPositions.map((dart) => dart.points), [0, 60, 60]);
    expect(player.points, game.score.scored.first);
  });

  test('Double-in and misses are represented in scoring and hit shares', () {
    final doubleIn = MatchLog(
      id: 'double-in',
      mode: '301',
      doubleIn: true,
      players: const [_first],
    ).add(Hit(20, 3)).add(Hit(20, 2)).add(Hit(20));
    final doubleInStats = MatchStatistics.fromMatch(doubleIn).players.single;
    expect(doubleInStats.dartPositions.map((dart) => dart.points), [0, 40, 20]);

    final misses = _start().add(Hit(0)).add(Hit(20));
    final missStats = MatchStatistics.fromMatch(misses).players.single;
    expect(missStats.fieldPercent(0), 50);
    expect(missStats.ringPercent(0), 50);
  });

  test('profile aggregates and head-to-head use match snapshots', () {
    final firstMatch = _start(
      mode: '101',
      players: const [_first, _second],
    ).add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2));
    final secondMatch = MatchLog(
      id: 'second-game',
      mode: '101',
      players: const [_second, _first],
    ).add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2));
    final matches = [
      MatchStatistics.fromMatch(firstMatch),
      MatchStatistics.fromMatch(secondMatch),
    ];
    final aggregate = PlayerStatistics.fromMatches(
      id: 'first',
      name: 'First',
      matches: matches,
    );
    final headToHead = HeadToHeadStatistics(
      playerId: 'first',
      opponentId: 'second',
      matches: matches,
    );

    expect(aggregate.matchesPlayed, 2);
    expect(aggregate.matchesWon, 1);
    expect(aggregate.dartPositions.first.darts, 1);
    expect(headToHead.matches.length, 2);
    expect(headToHead.matchesWon, 1);
    expect(headToHead.matchesLost, 1);
    expect(headToHead.legsWon, 1);
    expect(headToHead.opponentLegsWon, 1);
  });
}

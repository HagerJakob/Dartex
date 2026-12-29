import 'dart:math' as math;

import 'package:darts_core/match.dart';
import 'package:darts_models/player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const p = Player(id: 'a', name: 'A', color: 1);
  MatchLog start({
    String mode = '301',
    bool doubleOut = true,
    int count = 1,
    int target = 1,
  }) => MatchLog(
    id: 'x',
    mode: mode,
    doubleOut: doubleOut,
    target: target,
    players: [
      for (var i = 0; i < count; i++) p.copyWith(id: '$i', name: 'Player $i'),
    ],
  );
  final t = Hit(20, 3), miss = Hit(0);
  test('501 rotation, snapshot and undo', () {
    final g = start(mode: '501', count: 4).add(t).add(t).add(t);
    expect(g.score.points, [321, 501, 501, 501]);
    expect(g.score.active, 1);
    final back = MatchLog.restore(g.snapshot).undo();
    expect(back.score.turn.length, 2);
    expect(back.revision, 4);
    expect(back.score.active, 0);
    expect(back.score.points.first, 381);
  });
  test('Double out restores all darts of a bust visit', () {
    final g = start().add(t).add(t).add(t).add(t);
    final bust = g.add(t);
    expect(bust.score.notice, contains('Bust'));
    expect(bust.score.points.single, 121);
    expect(bust.undo().score.points.single, 61);
    final close = g.add(Hit(17, 3));
    expect(close.add(Hit(10)).score.points.single, 121);
    expect(close.add(Hit(20)).score.points.single, 121);
    final end = close.add(Hit(5, 2));
    expect(end.score.winner, 0);
    expect(end.undo().score.winner, isNull);
    expect(() => end.add(t), throwsStateError);
  });
  test('Bull finish and straight out', () {
    final base = start().add(t).add(t).add(t).add(t).add(Hit(11));
    expect(base.add(Hit(25, 2)).score.winner, 0);
    expect(
      start(doubleOut: false)
          .add(t)
          .add(t)
          .add(t)
          .add(t)
          .add(t)
          .add(Hit(1))
          .score
          .winner,
      0,
    );
    expect(() => Hit(25, 3), throwsArgumentError);
    expect(() => Hit(21), throwsArgumentError);
  });
  test('Next leg changes opener, undo returns to finishing dart', () {
    final g = start(count: 2, target: 2)
        .add(t)
        .add(t)
        .add(t)
        .add(miss)
        .add(miss)
        .add(miss)
        .add(t)
        .add(Hit(11))
        .add(Hit(25, 2));
    expect(g.score.legs, [1, 0]);
    expect(g.score.totalLegs, [1, 0]);
    expect(g.score.active, 1);
    expect(g.score.leg, 2);
    expect(g.score.points, [301, 301]);
    expect(g.undo().score.points, [50, 301]);
  });
  test('Cricket excess scores only against open targets', () {
    final g = start(
      mode: 'Cricket',
      count: 2,
    ).add(Hit(20, 2)).add(t).add(miss).add(t).add(t).add(miss).add(t);
    expect(g.score.points, [40, 0]);
    expect(g.score.marks.first.first, 3);
    expect(g.score.marks.last.first, 3);
  });
  test('Solo Cricket needs three bulls', () {
    var g = start(mode: 'Cricket');
    for (final n in cricketTargets.take(6)) {
      g = g.add(Hit(n, 3));
    }
    g = g.add(Hit(25, 2));
    expect(g.score.winner, isNull);
    expect(g.add(Hit(25)).score.winner, 0);
  });
  test('Custom start, best of and set format remain restorable', () {
    final custom = MatchLog(
      id: 'custom',
      mode: '101',
      target: 2,
      setsToWin: 2,
      bestOf: true,
      players: [const Player(id: 'a', name: 'A', color: 1)],
    );
    expect(custom.startPoints, 101);
    expect(custom.target, 2);
    expect(custom.setsToWin, 2);
    expect(custom.bestOf, isTrue);
    expect(MatchLog.restore(custom.snapshot).snapshot, custom.snapshot);
  });
  test('Best of three sets needs two set wins', () {
    var game = MatchLog(
      id: 'best-of-three',
      mode: '101',
      target: 2,
      setsToWin: 2,
      bestOf: true,
      players: [const Player(id: 'a', name: 'A', color: 1)],
    );
    MatchLog winSet(MatchLog current) =>
        current.add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2));

    game = winSet(game);
    expect(game.score.legs.single, 1);
    expect(game.score.totalLegs.single, 1);
    expect(game.score.sets.single, 0);
    game = winSet(game);
    expect(game.score.sets.single, 1);
    expect(game.score.totalLegs.single, 2);
    expect(game.score.winner, isNull);
    game = winSet(game);
    expect(game.score.legs.single, 1);
    expect(game.score.totalLegs.single, 3);
    expect(game.score.winner, isNull);
    game = winSet(game);
    expect(game.score.sets.single, 2);
    expect(game.score.totalLegs.single, 4);
    expect(game.score.winner, 0);
  });
  test('Bot levels have a monotonic and measurable accuracy curve', () {
    final accuracies = <double>[];
    for (var level = 1; level <= 9; level++) {
      final game = MatchLog(
        id: 'bot-$level',
        mode: '501',
        bots: [level, 0],
        players: [
          const Player(id: 'bot', name: 'Bot', color: 1),
          const Player(id: 'human', name: 'Human', color: 2),
        ],
      );
      final random = math.Random(100 + level);
      var exact = 0;
      const attempts = 3000;
      for (var attempt = 0; attempt < attempts; attempt++) {
        final hit = botThrow(game, random);
        if (hit.field == 20 && hit.factor == 3) exact++;
      }
      accuracies.add(exact / attempts);
    }
    for (var i = 1; i < accuracies.length; i++) {
      expect(accuracies[i], greaterThan(accuracies[i - 1]));
    }
    expect(accuracies.first, closeTo(.12, .03));
    expect(accuracies.last, closeTo(.78, .03));
  });
  test('Bot throws are scored by the normal X01 and Cricket rules', () {
    for (var level = 1; level <= 9; level++) {
      for (final mode in ['501', 'Cricket']) {
        var game = MatchLog(
          id: '$mode-$level',
          mode: mode,
          doubleIn: mode != 'Cricket',
          doubleOut: mode != 'Cricket',
          bots: [level, 0],
          players: [
            const Player(id: 'bot', name: 'Bot', color: 1),
            const Player(id: 'human', name: 'Human', color: 2),
          ],
        );
        final random = math.Random(level * 31);
        for (var dart = 0; dart < 120 && game.score.winner == null; dart++) {
          if (!game.botTurn) {
            game = game.add(Hit(0));
            continue;
          }
          final wasOpen = game.score.opened[game.score.active];
          final throwResult = botThrow(game, random);
          final next = game.add(throwResult);
          if (mode != 'Cricket') {
            if (!wasOpen && throwResult.factor != 2) {
              expect(next.score.opened[0], isFalse);
              expect(next.score.points[0], game.score.points[0]);
            }
            if (next.score.winner == 0) {
              expect(throwResult.factor, 2);
            }
          }
          game = next;
        }
      }
    }
  });
  test('Only the active bot can produce a throw', () {
    final game = MatchLog(
      id: 'human-turn',
      mode: '501',
      bots: const [1, 0],
      revision: 3,
      players: [
        const Player(id: 'bot', name: 'Bot', color: 1),
        const Player(id: 'human', name: 'Human', color: 2),
      ],
      hits: [Hit(0), Hit(0), Hit(0)],
    );
    expect(game.botTurn, isFalse);
    expect(() => botThrow(game, math.Random(1)), throwsStateError);
  });
}

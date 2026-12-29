import 'dart:convert';
import 'dart:math' as math;

import 'package:darts_models/darts_models.dart';
import 'package:darts_models/player.dart';

const cricketTargets = [20, 19, 18, 17, 16, 15, 25];
const gameModes = ['501', '301', 'Cricket'];

class Hit {
  final int field, factor;
  Hit(this.field, [this.factor = 1]) {
    if (field < 0 ||
        (field > 20 && field != 25) ||
        factor < 1 ||
        factor > 3 ||
        (field == 25 && factor == 3) ||
        (field == 0 && factor != 1)) {
      throw ArgumentError('Ungültiger Wurf');
    }
  }
  int get points => field * factor;
  String get label => field == 0
      ? 'Miss'
      : field == 25
      ? (factor == 2 ? 'Bullseye' : 'Bull')
      : '${['', 'S', 'D', 'T'][factor]}$field';
}

/// An immutable log. Replaying a prefix restores a turn even across leg boundaries.
class MatchLog {
  final String id, mode;
  final List<Player> players;
  final int target, revision;
  final bool doubleOut, doubleIn, bestOf;
  final int setsToWin;
  final List<int> bots;
  int get startPoints => int.tryParse(mode) ?? 0;
  bool get botTurn => score.winner == null && bots[score.active] > 0;
  List<Hit> get finish => cricket || score.winner != null
      ? []
      : checkout(
          score.points[score.active],
          3 - score.turn.length,
          doubleOut: doubleOut,
          needsDouble: !score.opened[score.active],
        );
  final List<Hit> hits;
  MatchLog({
    required this.id,
    required this.mode,
    required List<Player> players,
    this.target = 1,
    this.setsToWin = 1,
    this.doubleIn = false,
    this.bestOf = false,
    List<int>? bots,
    this.doubleOut = true,
    this.revision = 0,
    List<Hit> hits = const [],
  }) : bots = List.unmodifiable(bots ?? List<int>.filled(players.length, 0)),
       players = List.unmodifiable(players),
       hits = List.unmodifiable(hits) {
    if (id.isEmpty ||
        (!cricket && (startPoints < 101 || startPoints > 1001)) ||
        this.bots.length != players.length ||
        !this.bots.contains(0) ||
        this.bots.any((v) => v < 0 || v > 9) ||
        setsToWin < 1 ||
        setsToWin > 11 ||
        players.isEmpty ||
        players.length > 4 ||
        target < 1 ||
        target > 11 ||
        players.map((p) => p.id).toSet().length != players.length ||
        revision < hits.length) {
      throw ArgumentError('Ungültiges Match');
    }
  }
  bool get cricket => mode == 'Cricket';
  late final score = Score._(this);
  MatchLog _replace(List<Hit> next) => MatchLog(
    id: id,
    mode: mode,
    players: players,
    target: target,
    setsToWin: setsToWin,
    bots: bots,
    bestOf: bestOf,
    doubleIn: doubleIn,
    doubleOut: doubleOut,
    revision: revision + 1,
    hits: next,
  );
  MatchLog add(Hit hit) {
    if (score.winner != null) {
      throw StateError('Match abgeschlossen');
    }
    return _replace([...hits, hit]);
  }

  MatchLog undoHuman() {
    final index = score.lastHuman;
    if (index == null) {
      throw StateError('Kein Spielerwurf');
    }
    return _replace(hits.sublist(0, index));
  }

  MatchLog undo() {
    if (hits.isEmpty) {
      throw StateError('Kein Wurf');
    }
    return _replace(hits.sublist(0, hits.length - 1));
  }

  Snapshot get snapshot => (
    sessionId: id,
    revision: revision,
    payload: jsonEncode({
      'version': 2,
      'sets': setsToWin,
      'bots': bots,
      'bestOf': bestOf,
      'doubleIn': doubleIn,
      'mode': mode,
      'target': target,
      'doubleOut': doubleOut,
      'players': [for (final p in players) p.copyWith(photo: null).toJson()],
      'hits': [for (final h in hits) h.field * 4 + h.factor],
    }),
  );
  factory MatchLog.restore(Snapshot snap) {
    final map = jsonDecode(snap.payload) as Map<String, dynamic>;
    if (map['version'] != 1 && map['version'] != 2) {
      throw const FormatException('Matchversion');
    }
    final log = MatchLog(
      id: snap.sessionId,
      revision: snap.revision,
      mode: map['mode'] as String,
      target: map['target'] as int,
      setsToWin: map['sets'] as int? ?? 1,
      bestOf: map['bestOf'] as bool? ?? false,
      doubleIn: map['doubleIn'] as bool? ?? false,
      bots: (map['bots'] as List<dynamic>?)?.cast<int>(),
      doubleOut: map['doubleOut'] as bool,
      players: [
        for (final p in map['players'] as List<dynamic>)
          Player.fromJson(p as Map<String, dynamic>),
      ],
      hits: [
        for (final n in (map['hits'] as List<dynamic>).cast<int>())
          Hit(n ~/ 4, n % 4),
      ],
    );
    log.score;
    return log;
  }
}

class Score {
  late List<int> points, legs, totalLegs, sets, darts, scored;
  late List<bool> opened;
  int set = 1, legInSet = 1;
  int? lastHuman;
  double average(int i) => darts[i] == 0 ? 0 : scored[i] * 3 / darts[i];
  late List<List<int>> marks;
  int active = 0, leg = 1;
  int? winner;
  List<Hit> turn = [];
  late List<ThrowResult> throwResults;
  String notice = '';
  Score._(MatchLog game) {
    final count = game.players.length;
    legs = List.filled(count, 0);
    totalLegs = List.filled(count, 0);
    sets = List.filled(count, 0);
    darts = List.filled(count, 0);
    scored = List.filled(count, 0);
    var visitStart = 0;
    var wasOpen = false;
    var starter = 0;
    var visitId = -1;
    var visitEventStart = 0;
    final events = <ThrowResult>[];
    void reset() {
      opened = List.filled(count, game.cricket || !game.doubleIn);
      points = List.filled(count, game.cricket ? 0 : int.parse(game.mode));
      marks = List.generate(count, (_) => List.filled(7, 0));
      active = starter % count;
      turn = [];
    }

    reset();
    for (final (index, h) in game.hits.indexed) {
      if (winner != null) {
        throw const FormatException('Wurf nach Spielende');
      }
      final i = active;
      final name = game.players[i].name;
      if (game.bots[i] == 0) {
        lastHuman = index;
      }
      if (turn.isEmpty) {
        visitId++;
        visitEventStart = events.length;
        visitStart = points[i];
        wasOpen = opened[i];
      }
      final position = turn.length + 1;
      final route = game.cricket
          ? const <Hit>[]
          : checkout(
              points[i],
              3 - turn.length,
              doubleOut: game.doubleOut,
              needsDouble: !opened[i],
            );
      final checkoutValue = route.isEmpty ? null : points[i];
      darts[i]++;
      turn.add(h);
      final prior = points[i];
      var won = false, bust = false;
      notice = '';
      if (game.cricket) {
        final k = cricketTargets.indexOf(h.field);
        if (k >= 0) {
          final total = marks[i][k] + h.factor;
          marks[i][k] = math.min(total, 3);
          if (total > 3 && marks.any((row) => row[k] < 3)) {
            points[i] += (total - 3) * h.field;
          }
        }
        won =
            marks[i].every((v) => v == 3) &&
            points.every((v) => v <= points[i]);
      } else {
        if (h.factor == 2) {
          opened[i] = true;
        }
        final left = points[i] - (opened[i] ? h.points : 0);
        bust =
            left < 0 ||
            (game.doubleOut && (left == 1 || (left == 0 && h.factor != 2)));
        if (bust) {
          points[i] = visitStart;
          opened[i] = wasOpen;
        } else {
          points[i] = left;
          won = left == 0;
        }
      }
      final scoredBefore = scored[i];
      scored[i] += game.cricket ? points[i] - prior : prior - points[i];
      final earned = scored[i] - scoredBefore;
      if (won) {
        legs[i]++;
        totalLegs[i]++;
        final wonSet = legs[i] == game.target;
        if (wonSet) {
          sets[i]++;
        }
        if (sets[i] == game.setsToWin) {
          winner = i;
          notice = '$name gewinnt das Match';
        } else {
          if (wonSet) {
            notice = '$name gewinnt Satz $set';
            set++;
            legInSet = 1;
            legs = List.filled(count, 0);
            starter = set - 1;
          } else {
            notice = '$name gewinnt Leg $legInSet';
            legInSet++;
            starter++;
          }
          leg++;
          reset();
        }
      } else if (bust || turn.length == 3) {
        final total = visitStart - points[i];
        notice = bust
            ? 'Bust · $name bleibt bei ${points[i]}'
            : game.cricket
            ? '$name · ${turn.map((d) => d.label).join('  ')}'
            : '$name · $total Punkte';
        active = (i + 1) % count;
        turn = [];
      }
      events.add(
        ThrowResult(
          playerIndex: i,
          visit: visitId,
          position: position,
          hit: h,
          points: bust ? 0 : earned,
          checkoutValue: checkoutValue,
          bust: bust,
          wonLeg: won,
        ),
      );
      if (bust) {
        for (var event = visitEventStart; event < events.length; event++) {
          events[event] = events[event].copyWith(points: 0);
        }
      }
    }
    sets = List.unmodifiable(sets);
    totalLegs = List.unmodifiable(totalLegs);
    scored = List.unmodifiable(scored);
    darts = List.unmodifiable(darts);
    opened = List.unmodifiable(opened);
    points = List.unmodifiable(points);
    legs = List.unmodifiable(legs);
    marks = List.unmodifiable(marks.map((row) => List<int>.unmodifiable(row)));
    turn = List.unmodifiable(turn);
    throwResults = List.unmodifiable(events);
  }
}

class ThrowResult {
  const ThrowResult({
    required this.playerIndex,
    required this.visit,
    required this.position,
    required this.hit,
    required this.points,
    required this.checkoutValue,
    required this.bust,
    required this.wonLeg,
  });
  final int playerIndex, visit, position, points;
  final Hit hit;
  final int? checkoutValue;
  final bool bust, wonLeg;

  ThrowResult copyWith({int? points}) => ThrowResult(
    playerIndex: playerIndex,
    visit: visit,
    position: position,
    hit: hit,
    points: points ?? this.points,
    checkoutValue: checkoutValue,
    bust: bust,
    wonLeg: wonLeg,
  );
}

final _doubles = [for (int n = 20; n >= 1; n--) Hit(n, 2), Hit(25, 2)];
final _singles = [for (int n = 20; n >= 1; n--) Hit(n), Hit(25)];
final _targets = [
  for (int n = 20; n >= 1; n--) Hit(n, 3),
  ..._singles,
  ..._doubles,
];

/// Shortest legal finish within this visit. Prefer a single setup dart where possible.
List<Hit> checkout(
  int left,
  int remaining, {
  required bool doubleOut,
  bool needsDouble = false,
}) {
  if (remaining < 1 ||
      left <= 0 ||
      left > 60 * remaining - (doubleOut ? 10 : 0)) {
    return [];
  }
  for (final last
      in doubleOut || needsDouble
          ? _doubles
          : [..._singles, ..._doubles, ..._targets]) {
    if (last.points == left) return [last];
  }
  if (remaining == 1) return [];
  final options = needsDouble
      ? _doubles
      : left <= 60
      ? [..._singles, ..._targets]
      : _targets;
  List<Hit> best = [];
  for (final hit in options) {
    if (hit.points >= left) continue;
    final tail = checkout(
      left - hit.points,
      remaining - 1,
      doubleOut: doubleOut,
    );
    if (tail.isEmpty) continue;
    if (tail.length == 1) return [hit, ...tail];
    if (best.isEmpty) {
      best = [hit, ...tail];
    }
  }
  return best;
}

const _botAccuracy = [0, .12, .18, .24, .31, .39, .48, .58, .68, .78];
const _boardOrder = [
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

Hit _botAim(MatchLog game) {
  final score = game.score;
  final player = score.active;
  if (game.cricket) {
    var close = -1;
    var priority = -1;
    for (var target = 0; target < cricketTargets.length; target++) {
      if (score.marks[player][target] == 3) continue;
      final opponentOpen = score.marks.indexed.any(
        (entry) => entry.$1 != player && entry.$2[target] < 3,
      );
      final value =
          (opponentOpen ? 1000 : 0) +
          cricketTargets[target] * 10 +
          score.marks[player][target];
      if (value > priority) {
        close = target;
        priority = value;
      }
    }
    if (close >= 0) {
      return Hit(cricketTargets[close], close == 6 ? 2 : 3);
    }

    for (var target = 0; target < cricketTargets.length; target++) {
      if (score.marks.indexed.any(
        (entry) => entry.$1 != player && entry.$2[target] < 3,
      )) {
        return Hit(cricketTargets[target], target == 6 ? 2 : 3);
      }
    }
    return Hit(0);
  }

  final route = game.finish;
  if (route.isNotEmpty) return route.first;
  if (!score.opened[player]) return Hit(20, 2);

  final left = score.points[player];
  if (!game.doubleOut) return Hit(20, 3);

  const preferredLeaves = [32, 40, 24, 16, 36, 48, 20, 8];
  Hit? setup;
  var best = -1;
  for (final hit in _targets) {
    final remainder = left - hit.points;
    if (remainder <= 1 || checkout(remainder, 3, doubleOut: true).isEmpty) {
      continue;
    }
    final preferred = preferredLeaves.indexOf(remainder);
    final value =
        (preferred < 0 ? 0 : preferredLeaves.length - preferred) * 100 +
        hit.points;
    if (value > best) {
      setup = hit;
      best = value;
    }
  }
  return setup ?? (left > 60 ? Hit(20, 3) : Hit(0));
}

Hit _botDart(Hit aim, int level, math.Random random) {
  final roll = random.nextDouble();
  final accuracy = _botAccuracy[level];
  if (roll < accuracy) return aim;

  final miss = (roll - accuracy) / (1 - accuracy);
  if (aim.field == 25) {
    if (miss < .58) return Hit(25, aim.factor == 2 ? 1 : 2);
    if (miss < .82) return Hit(random.nextBool() ? 20 : 1);
    return Hit(0);
  }
  if (aim.factor > 1 && miss < .42) return Hit(aim.field);

  final index = _boardOrder.indexOf(aim.field);
  if (index < 0 || miss >= .8) return Hit(0);
  final neighbor =
      _boardOrder[(index + (random.nextBool() ? 1 : _boardOrder.length - 1)) %
          _boardOrder.length];
  final multiplier = aim.factor > 1 && random.nextDouble() < .28
      ? aim.factor
      : 1;
  return Hit(neighbor, multiplier);
}

/// Local practice opponent. All outcomes still pass through the normal scorer.
Hit botThrow(MatchLog game, math.Random random) {
  if (!game.botTurn) {
    throw StateError('Kein Bot am Zug');
  }
  return _botDart(_botAim(game), game.bots[game.score.active], random);
}

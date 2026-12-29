import 'dart:convert';

import 'package:darts_core/match.dart';
import 'package:darts_models/darts_models.dart';

Snapshot tvMatchSnapshot(
  MatchLog game, {
  bool closed = false,
  String? appearance,
}) {
  final score = game.score;
  final throws = score.throwResults;
  final lastVisit = throws.isEmpty ? null : throws.last.visit;
  final active = score.winner ?? score.active;
  return (
    sessionId: game.id,
    revision: game.revision + (closed ? 1 : 0),
    payload: jsonEncode({
      'version': 3,
      'appearance': ?appearance,
      'mode': game.mode,
      'phase': closed
          ? (score.winner == null ? 'aborted' : 'completed')
          : 'live',
      'active': active,
      'players': [
        for (final (i, player) in game.players.indexed)
          {
            'name': player.name,
            'points': score.points[i],
            'average': score.average(i),
            'legs': score.legs[i],
            'sets': score.sets[i],
          },
      ],
      'dartCount': throws.length,
      'board': [
        for (final dart in throws.reversed.take(3).toList().reversed)
          if (dart.visit == lastVisit) dart.hit.field * 4 + dart.hit.factor,
      ],
      'boardPlayer': throws.isEmpty ? null : throws.last.playerIndex,
      'turn': [for (final hit in score.turn) hit.label],
      'finish': [for (final hit in game.finish) hit.label],
    }),
  );
}

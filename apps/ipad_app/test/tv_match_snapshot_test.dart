import 'dart:convert';

import 'package:darts_core/match.dart';
import 'package:darts_design_system/personalization.dart';
import 'package:darts_models/player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ipad_app/tv_match_snapshot.dart';

void main() {
  test('TV keeps the last visit after the active player changes', () {
    final game = MatchLog(
      id: 'match',
      mode: '501',
      players: const [
        Player(id: 'a', name: 'Alex', color: 0),
        Player(id: 'b', name: 'Chris', color: 0),
      ],
    ).add(Hit(20, 3)).add(Hit(20, 3)).add(Hit(20, 3));
    final appearance = original.encode();
    final snapshot = tvMatchSnapshot(game, appearance: appearance);
    final payload = jsonDecode(snapshot.payload) as Map<String, dynamic>;
    expect(payload['active'], 1);
    expect(payload['appearance'], appearance);
    expect(payload['boardPlayer'], 0);
    expect(payload['board'], [83, 83, 83]);
    expect(payload['turn'], isEmpty);
    expect((payload['players'] as List).first, containsPair('points', 321));
    final closed = tvMatchSnapshot(game, closed: true);
    expect(closed.revision, snapshot.revision + 1);
    expect(jsonDecode(closed.payload), containsPair('phase', 'aborted'));
  });
}

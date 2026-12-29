import 'dart:convert';

import 'package:darts_models/darts_models.dart';

typedef DisplayPlayer = ({
  String name,
  int points,
  double average,
  int legs,
  int sets,
});

typedef DisplayMatch = ({
  List<DisplayPlayer> players,
  int active,
  int? boardPlayer,
  List<DisplayHit> board,
  List<String> turn,
  List<String> finish,
});

class DisplayHit {
  const DisplayHit({required this.field, required this.factor});

  final int field;
  final int factor;

  String get label => switch ((field, factor)) {
    (0, _) => 'MISS',
    (25, 1) => 'BULL',
    (25, 2) => 'BULLSEYE',
    (_, 1) => 'S$field',
    (_, 2) => 'D$field',
    (_, 3) => 'T$field',
    _ => 'TREFFER',
  };
}

class DisplayState {
  const DisplayState({
    required this.sessionId,
    required this.revision,
    required this.mode,
    required this.dartCount,
    required this.lastHit,
    this.match,
  });

  final String sessionId;
  final int revision;
  final String mode;
  final int dartCount;
  final DisplayHit? lastHit;
  final DisplayMatch? match;

  static DisplayState? tryParse(Snapshot snapshot) {
    try {
      final payload = jsonDecode(snapshot.payload);
      if (payload is Map<String, dynamic> && payload['version'] == 3) {
        return _parseMatch(snapshot, payload);
      }
      if (payload is! Map<String, dynamic> ||
          (payload['version'] != 1 && payload['version'] != 2) ||
          payload['mode'] is! String ||
          payload['hits'] is! List) {
        return null;
      }
      final hits = (payload['hits'] as List).cast<int>();
      final last = hits.isEmpty ? null : _decodeHit(hits.last);
      if (hits.isNotEmpty && last == null) return null;
      return DisplayState(
        sessionId: snapshot.sessionId,
        revision: snapshot.revision,
        mode: payload['mode'] as String,
        dartCount: hits.length,
        lastHit: last,
      );
    } on Object {
      return null;
    }
  }

  static DisplayState? _parseMatch(
    Snapshot snapshot,
    Map<String, dynamic> map,
  ) {
    if (map['phase'] != 'live') return null;
    final players = [
      for (final player
          in (map['players'] as List).cast<Map<String, dynamic>>())
        (
          name: player['name'] as String,
          points: player['points'] as int,
          average: (player['average'] as num).toDouble(),
          legs: player['legs'] as int,
          sets: player['sets'] as int,
        ),
    ];
    final active = map['active'] as int;
    final boardPlayer = map['boardPlayer'] as int?;
    if (players.isEmpty ||
        players.length > 4 ||
        active < 0 ||
        active >= players.length ||
        (boardPlayer != null &&
            (boardPlayer < 0 || boardPlayer >= players.length))) {
      return null;
    }
    final board = (map['board'] as List).cast<int>().map(_decodeHit).toList();
    final turn = (map['turn'] as List).cast<String>().toList();
    final finish = (map['finish'] as List).cast<String>().toList();
    if (board.length > 3 ||
        board.contains(null) ||
        turn.length > 3 ||
        finish.length > 3) {
      return null;
    }
    return DisplayState(
      sessionId: snapshot.sessionId,
      revision: snapshot.revision,
      mode: map['mode'] as String,
      dartCount: map['dartCount'] as int,
      lastHit: board.lastOrNull,
      match: (
        players: players,
        active: active,
        boardPlayer: boardPlayer,
        board: board.nonNulls.toList(),
        turn: turn,
        finish: finish,
      ),
    );
  }

  static DisplayHit? _decodeHit(int value) {
    final field = value ~/ 4;
    final factor = value % 4;
    if ((field < 0 || field > 20) && field != 25) return null;
    if (factor < 1 || factor > 3) return null;
    if ((field == 0 && factor != 1) || (field == 25 && factor == 3)) {
      return null;
    }
    return DisplayHit(field: field, factor: factor);
  }
}

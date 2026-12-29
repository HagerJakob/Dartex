import 'package:darts_models/darts_models.dart';
import 'package:drift/drift.dart';

abstract interface class MatchStore {
  Future<Snapshot?> current();
  Future<List<StoredMatch>> completed();
  Future<StoredMatch?> completedById(String id);
  Future<void> commitMatch(Snapshot state, {required int expected});
  Future<void> finish(Snapshot state, {required bool completed});
}

class StoredMatch {
  const StoredMatch({
    required this.snapshot,
    required this.startedAt,
    required this.finishedAt,
  });
  final Snapshot snapshot;
  final DateTime? startedAt, finishedAt;
}

class StaleMatch implements Exception {
  const StaleMatch();
}

mixin MatchTables on GeneratedDatabase implements MatchStore {
  Future<void> createMatches() async {
    await customStatement(
      'CREATE TABLE matches(id TEXT PRIMARY KEY NOT NULL, revision INTEGER NOT NULL, payload TEXT NOT NULL, status TEXT NOT NULL, started_at INTEGER, finished_at INTEGER)',
    );
    await customStatement(
      "CREATE UNIQUE INDEX one_live_match ON matches(status) WHERE status='live'",
    );
    await customStatement(
      'CREATE TABLE match_outbox(id TEXT PRIMARY KEY NOT NULL, revision INTEGER NOT NULL)',
    );
  }

  @override
  Future<Snapshot?> current() async {
    final row = await customSelect("SELECT * FROM matches WHERE status='live'")
        .getSingleOrNull();
    return row == null
        ? null
        : (
            sessionId: row.read<String>('id'),
            revision: row.read<int>('revision'),
            payload: row.read<String>('payload'),
          );
  }

  StoredMatch _storedMatch(QueryRow row) {
    final startedAt = row.read<int?>('started_at');
    final finishedAt = row.read<int?>('finished_at');
    return StoredMatch(
      snapshot: (
        sessionId: row.read<String>('id'),
        revision: row.read<int>('revision'),
        payload: row.read<String>('payload'),
      ),
      startedAt: startedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(startedAt, isUtc: true),
      finishedAt: finishedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(finishedAt, isUtc: true),
    );
  }

  @override
  Future<List<StoredMatch>> completed() async {
    final rows = await customSelect(
      "SELECT * FROM matches WHERE status='completed' ORDER BY finished_at DESC, started_at DESC, id",
    ).get();
    return rows.map(_storedMatch).toList(growable: false);
  }

  @override
  Future<StoredMatch?> completedById(String id) async {
    final row = await customSelect(
      "SELECT * FROM matches WHERE id=? AND status='completed'",
      variables: [Variable(id)],
    ).getSingleOrNull();
    return row == null ? null : _storedMatch(row);
  }

  Future<void> _write(Snapshot next, int expected, String status) =>
      transaction(() async {
        if (next.revision != expected + 1) {
          throw const StaleMatch();
        }
        final live = await current();
        if (expected < 0) {
          if (live != null) {
            throw const StaleMatch();
          }
          await customStatement(
            "INSERT INTO matches (id,revision,payload,status,started_at,finished_at) VALUES(?,?,?,'live',?,NULL)",
            [
              next.sessionId,
              next.revision,
              next.payload,
              DateTime.now().toUtc().millisecondsSinceEpoch,
            ],
          );
        } else {
          if (live?.sessionId != next.sessionId || live?.revision != expected) {
            throw const StaleMatch();
          }
          final count = await customUpdate(
            "UPDATE matches SET revision=?,payload=?,status=?,finished_at=? WHERE id=? AND revision=? AND status='live'",
            variables: [
              Variable(next.revision),
              Variable(next.payload),
              Variable(status),
              Variable(
                status == 'live'
                    ? null
                    : DateTime.now().toUtc().millisecondsSinceEpoch,
              ),
              Variable(next.sessionId),
              Variable(expected),
            ],
          );
          if (count != 1) {
            throw const StaleMatch();
          }
        }
        // Only the latest complete state needs to be queued per match.
        await customStatement(
          'INSERT OR REPLACE INTO match_outbox VALUES(?,?)',
          [next.sessionId, next.revision],
        );
      });
  @override
  Future<void> commitMatch(Snapshot state, {required int expected}) =>
      _write(state, expected, 'live');
  @override
  Future<void> finish(Snapshot state, {required bool completed}) => _write(
    (
      sessionId: state.sessionId,
      revision: state.revision + 1,
      payload: state.payload,
    ),
    state.revision,
    completed ? 'completed' : 'aborted',
  );
}

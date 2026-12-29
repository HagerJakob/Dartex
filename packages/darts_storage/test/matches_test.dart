import 'dart:io';
import 'dart:convert';

import 'package:darts_models/player.dart';
import 'package:darts_storage/players.dart';
import 'package:darts_storage/matches.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Preserve v1 roster, reopen active match, reject stale revision, close',
    () async {
      final dir = await Directory.systemTemp.createTemp('matches');
      final file = File('${dir.path}/test.db');
      final legacy = sqlite3.open(file.path);
      legacy.execute(
        'CREATE TABLE players(id TEXT PRIMARY KEY NOT NULL,profile TEXT NOT NULL)',
      );
      legacy.execute('INSERT INTO players VALUES (?,?)', [
        'p',
        jsonEncode(const Player(id: 'p', name: 'Sam', color: 0).toJson()),
      ]);
      legacy.userVersion = 1;
      legacy.close();
      final db = PlayerDatabase(NativeDatabase(file));
      expect((await db.list()).single.name, 'Sam');
      const start = (sessionId: 'm', revision: 0, payload: 'start');
      const next = (sessionId: 'm', revision: 1, payload: 'next');
      await db.commitMatch(start, expected: -1);
      await db.commitMatch(next, expected: 0);
      await db.close();
      final again = PlayerDatabase(NativeDatabase(file));
      try {
        expect(await again.current(), next);
        await expectLater(
          again.commitMatch(next, expected: 0),
          throwsA(isA<StaleMatch>()),
        );
        await expectLater(
          again.commitMatch(start, expected: -1),
          throwsA(isA<StaleMatch>()),
        );
        await again.finish(next, completed: true);
        expect(await again.current(), isNull);
        final history = await again.completed();
        expect(history.single.snapshot.sessionId, 'm');
        expect(history.single.snapshot.revision, 2);
        expect(history.single.startedAt, isNotNull);
        expect(history.single.finishedAt, isNotNull);
        expect((await again.completedById('m'))?.snapshot.payload, 'next');
        await again.commitMatch((
          sessionId: 'aborted',
          revision: 0,
          payload: 'abort',
        ), expected: -1);
        await again.finish((
          sessionId: 'aborted',
          revision: 0,
          payload: 'abort',
        ), completed: false);
        expect((await again.completed()).length, 1);
        expect(
          (await again
                  .customSelect(
                    "SELECT revision FROM match_outbox WHERE id='m'",
                  )
                  .getSingle())
              .read<int>('revision'),
          2,
        );
      } finally {
        await again.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test('Migrate version 2 history without inventing timestamps', () async {
    final dir = await Directory.systemTemp.createTemp('matches-v2');
    final file = File('${dir.path}/test.db');
    final legacy = sqlite3.open(file.path);
    legacy.execute(
      'CREATE TABLE players(id TEXT PRIMARY KEY NOT NULL,profile TEXT NOT NULL)',
    );
    legacy.execute(
      'CREATE TABLE matches(id TEXT PRIMARY KEY NOT NULL,revision INTEGER NOT NULL,payload TEXT NOT NULL,status TEXT NOT NULL)',
    );
    legacy.execute(
      "CREATE UNIQUE INDEX one_live_match ON matches(status) WHERE status='live'",
    );
    legacy.execute(
      'CREATE TABLE match_outbox(id TEXT PRIMARY KEY NOT NULL,revision INTEGER NOT NULL)',
    );
    legacy.execute("INSERT INTO matches VALUES ('old',4,'saved','completed')");
    legacy.userVersion = 2;
    legacy.close();

    final db = PlayerDatabase(NativeDatabase(file));
    try {
      final old = (await db.completed()).single;
      expect(old.snapshot.sessionId, 'old');
      expect(old.snapshot.revision, 4);
      expect(old.snapshot.payload, 'saved');
      expect(old.startedAt, isNull);
      expect(old.finishedAt, isNull);
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });
}

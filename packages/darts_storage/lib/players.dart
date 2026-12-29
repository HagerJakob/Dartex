import 'matches.dart';

import 'dart:convert';

import 'package:darts_models/player.dart';
import 'package:drift/drift.dart';

export 'open_stub.dart' if (dart.library.js_interop) 'open_web.dart';

abstract interface class PlayerStore {
  bool get singleTab;
  Future<List<Player>> list();
  Future<void> save(Player player);
  Future<void> remove(String id);
  Future<void> close();
}

/// One versioned document per player. Matches will reference only its UUID.
class PlayerDatabase extends GeneratedDatabase
    with MatchTables
    implements PlayerStore {
  PlayerDatabase(super.executor, {this.singleTab = false});
  @override
  final bool singleTab;
  @override
  int get schemaVersion => 3;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, from, to) async {
      if (from < 2) {
        await createMatches();
      }
      if (from == 2) {
        await customStatement(
          'ALTER TABLE matches ADD COLUMN started_at INTEGER',
        );
        await customStatement(
          'ALTER TABLE matches ADD COLUMN finished_at INTEGER',
        );
      }
    },
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE players(id TEXT PRIMARY KEY NOT NULL, profile TEXT NOT NULL)',
      );
      await createMatches();
    },
  );
  @override
  Future<List<Player>> list() async {
    final rows = await customSelect('SELECT profile FROM players').get();
    final result = rows.map((row) {
      final p = Player.fromJson(
        jsonDecode(row.read<String>('profile')) as Map<String, dynamic>,
      );
      if (p.version != 1) {
        throw const FormatException('Profilversion');
      }
      return p;
    }).toList();
    result.sort(
      (a, b) => a.favorite == b.favorite
          ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
          : a.favorite
          ? -1
          : 1,
    );
    return result;
  }

  @override
  Future<void> save(Player player) async {
    if (player.name.trim().isEmpty ||
        player.id.isEmpty ||
        player.version != 1) {
      throw ArgumentError('Ungültiges Profil');
    }
    await customStatement(
      'INSERT INTO players (id,profile) VALUES (?,?) ON CONFLICT(id) DO UPDATE SET profile=excluded.profile',
      [player.id, jsonEncode(player.toJson())],
    );
  }

  @override
  Future<void> remove(String id) =>
      customStatement('DELETE FROM players WHERE id=?', [id]);
}

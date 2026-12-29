import 'package:darts_core/match.dart';
import 'package:darts_models/darts_models.dart';
import 'package:darts_models/player.dart';
import 'package:darts_storage/matches.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ipad_app/main.dart';
import 'package:ipad_app/match_screen.dart';
import 'package:ipad_app/players.dart';

class MemoryMatch implements MatchStore {
  Snapshot? value;
  final List<StoredMatch> history = [];
  bool fail = false;
  @override
  Future<Snapshot?> current() async => value;
  @override
  Future<List<StoredMatch>> completed() async => List.unmodifiable(history);
  @override
  Future<StoredMatch?> completedById(String id) async {
    for (final match in history) {
      if (match.snapshot.sessionId == id) return match;
    }
    return null;
  }

  @override
  Future<void> commitMatch(Snapshot state, {required int expected}) async {
    if (fail) {
      throw StateError('offline');
    }
    value = state;
  }

  @override
  Future<void> finish(Snapshot state, {required bool completed}) async {
    if (completed) {
      final now = DateTime.now().toUtc();
      history.add(
        StoredMatch(
          snapshot: (
            sessionId: state.sessionId,
            revision: state.revision + 1,
            payload: state.payload,
          ),
          startedAt: now,
          finishedAt: now,
        ),
      );
    }
    value = null;
  }
}

void main() {
  testWidgets('Finished match opens result and local history', (tester) async {
    final db = MemoryMatch()
      ..value = MatchLog(
        id: 'result',
        mode: '101',
        target: 1,
        players: const [Player(id: 'winner', name: 'Alex', color: 1)],
      ).add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2)).snapshot;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [matchStoreProvider.overrideWith((ref) async => db)],
        child: const Dartex(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ergebnis ansehen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ergebnis bestätigen'));
    await tester.pumpAndSettle();

    expect(find.text('Match-Ergebnis'), findsOneWidget);
    expect(find.text('Alex gewinnt'), findsOneWidget);
    expect(find.text('Spielstatistik'), findsOneWidget);
    expect(find.text('3-Dart-Average'), findsOneWidget);
    await tester.ensureVisible(find.text('Spielverlauf'));
    await tester.tap(find.text('Spielverlauf'));
    await tester.pumpAndSettle();
    expect(find.text('Spielverlauf'), findsOneWidget);
    expect(find.text('Alex gewinnt'), findsOneWidget);
  });

  testWidgets('Statistics show saved profile averages and head-to-head', (
    tester,
  ) async {
    final first = const Player(id: 'first', name: 'Alex', color: 1);
    final second = const Player(id: 'second', name: 'Blair', color: 2);
    final firstGame = MatchLog(
      id: 'stats-first',
      mode: '101',
      players: [first, second],
    ).add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2));
    final secondGame = MatchLog(
      id: 'stats-second',
      mode: '101',
      players: [second, first],
    ).add(Hit(20, 3)).add(Hit(9)).add(Hit(16, 2));
    final now = DateTime.now().toUtc();
    final db = MemoryMatch()
      ..history.addAll([
        StoredMatch(
          snapshot: firstGame.snapshot,
          startedAt: now,
          finishedAt: now,
        ),
        StoredMatch(
          snapshot: secondGame.snapshot,
          startedAt: now.subtract(const Duration(days: 400)),
          finishedAt: now.subtract(const Duration(days: 400)),
        ),
      ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matchStoreProvider.overrideWith((ref) async => db),
          rosterProvider.overrideWith((ref) async => [first, second]),
        ],
        child: const Dartex(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Statistik'));
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();

    expect(find.text('Spielstatistik'), findsOneWidget);
    expect(find.text('Direkter Vergleich'), findsOneWidget);
    expect(find.textContaining('1–1 Siege'), findsOneWidget);
    expect(find.text('3-Dart-Average'), findsOneWidget);
    await tester.ensureVisible(find.text('24 Stunden'));
    await tester.tap(find.text('24 Stunden'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1–0 Siege'), findsOneWidget);
    await tester.ensureVisible(find.text('Gesamt'));
    await tester.tap(find.text('Gesamt'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1–1 Siege'), findsOneWidget);
    expect(find.text('Trefferverteilung'), findsOneWidget);
    expect(find.text('Feld-Heatmap'), findsOneWidget);
    final comparison = find.byKey(const ValueKey('head-to-head-first-second'));
    await tester.ensureVisible(comparison);
    await tester.tap(comparison);
    await tester.pumpAndSettle();
    expect(find.text('1. Dart Average'), findsOneWidget);
    expect(find.text('Letzte Begegnungen'), findsOneWidget);
    final otherProfile = find.byKey(
      const ValueKey('statistics-profile-second'),
    );
    await tester.ensureVisible(otherProfile);
    await tester.tap(otherProfile);
    await tester.pumpAndSettle();
    expect(find.text('Blair · Gesamt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Best of three setup stores two required set wins', (
    tester,
  ) async {
    final db = MemoryMatch();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [matchStoreProvider.overrideWith((ref) async => db)],
        child: const Dartex(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neues Spiel'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Best of'));
    await tester.tap(find.text('Best of'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Mehr Sätze'));
    await tester.tap(find.byTooltip('Mehr Sätze'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Mehr Legs pro Satz'));
    await tester.tap(find.byTooltip('Mehr Legs pro Satz'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Match starten'));
    await tester.tap(find.text('Match starten'));
    await tester.pumpAndSettle();

    final match = MatchLog.restore(db.value!);
    expect(match.bestOf, isTrue);
    expect(match.setsToWin, 2);
    expect(match.target, 2);
  });

  testWidgets('Player focus animates to the next horizontal box', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1180, 820);
    addTearDown(tester.view.reset);
    final db = MemoryMatch()
      ..value = MatchLog(
        id: 'focus',
        mode: '301',
        players: const [
          Player(id: 'a', name: 'Alex', color: 1),
          Player(id: 'b', name: 'Blair', color: 2),
        ],
      ).snapshot;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [matchStoreProvider.overrideWith((ref) async => db)],
        child: const Dartex(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Match fortsetzen'));
    await tester.pumpAndSettle();

    final alex = find.byKey(const ValueKey('player-box-a'));
    final blair = find.byKey(const ValueKey('player-box-b'));
    expect(
      tester.getSize(alex).width,
      greaterThan(tester.getSize(blair).width),
    );

    for (var dart = 0; dart < 3; dart++) {
      await tester.tap(find.widgetWithText(FilledButton, 'Miss'));
      await tester.pumpAndSettle();
    }

    expect(
      tester.getSize(blair).width,
      greaterThan(tester.getSize(alex).width),
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(1180, 820), Size(375, 667)]) {
    testWidgets('Save, restore and undo a dart $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final db = MemoryMatch();
      Future<void> start() async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [matchStoreProvider.overrideWith((ref) async => db)],
            child: const Dartex(),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await start();
      await tap(find.text('Neues Spiel'));
      await tap(find.text('Match starten'));
      await tap(find.text('Triple'));
      db.fail = true;
      await tap(find.text('20'));
      expect(db.value!.revision, 0);
      db.fail = false;
      await tap(find.text('20'));
      expect(find.text('441'), findsOneWidget);
      await start();
      await tap(find.textContaining('Match fortsetzen'));
      expect(find.text('441'), findsOneWidget);
      await tap(find.text('Zurücknehmen'));
      expect(find.text('501'), findsNWidgets(2));
      await tap(find.byTooltip('Match abbrechen'));
      await tap(find.text('Abbrechen'));
      expect(db.value, isNull);
    });
  }
}

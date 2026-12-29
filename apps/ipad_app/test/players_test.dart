import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:darts_models/player.dart';
import 'package:darts_storage/players.dart';
import 'package:ipad_app/main.dart';
import 'package:ipad_app/players.dart';

class FakeStore implements PlayerStore {
  final rows = <String, Player>{};
  @override
  bool get singleTab => false;
  @override
  Future<void> close() async {}
  @override
  Future<List<Player>> list() async => rows.values.toList();
  @override
  Future<void> save(Player p) async {
    rows[p.id] = p;
  }

  @override
  Future<void> remove(String id) async {
    rows.remove(id);
  }
}

void main() {
  for (final size in const [Size(1024, 768), Size(768, 1024), Size(375, 667)]) {
    testWidgets(
      'Create profile, edit, select instead of guest and confirm deletion $size',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        addTearDown(t.view.reset);
        final db = FakeStore();
        await t.pumpWidget(
          ProviderScope(
            overrides: [playerStoreProvider.overrideWith((ref) async => db)],
            child: const Dartex(),
          ),
        );
        await t.pumpAndSettle();
        Future<void> tap(Finder f) async {
          await t.ensureVisible(f);
          await t.tap(f);
          await t.pumpAndSettle();
        }

        await tap(find.text('Spieler'));
        await tap(find.text('Neues Profil'));
        await tap(find.text('Speichern'));
        expect(find.textContaining('Bitte gib'), findsOneWidget);
        await t.enterText(find.byType(TextFormField).first, 'Mira');
        await tap(find.byTooltip('Avatar 2'));
        await tap(find.text('Nationalität'));
        await t.enterText(find.byType(TextField).last, 'Öster');
        await t.pumpAndSettle();
        await tap(find.text('Österreich'));
        await tap(find.text('Speichern'));
        expect(db.rows.values.single.country, 'AT');
        await tap(find.byTooltip('Als Favorit markieren'));
        expect(db.rows.values.single.favorite, isTrue);
        await tap(find.text('Bearbeiten'));
        await t.enterText(find.byType(TextFormField).last, 'Blitz');
        await tap(find.text('Speichern'));
        expect(find.text('Blitz'), findsOneWidget);
        await tap(find.text('Zum Hauptmenü'));
        await tap(find.text('Neues Spiel'));
        await tap(find.text('Gast 1'));
        await tap(find.text('Mira'));
        expect(find.byType(PlayerBadge), findsNWidgets(2));
        expect(find.text('Mira'), findsOneWidget);
        await tap(find.text('Zum Hauptmenü'));
        await tap(find.text('Spieler'));
        await tap(find.byTooltip('Profil löschen'));
        await tap(find.text('Abbrechen'));
        expect(db.rows, isNotEmpty);
        await tap(find.byTooltip('Profil löschen'));
        await tap(find.text('Löschen'));
        expect(db.rows, isEmpty);
      },
    );
  }
}

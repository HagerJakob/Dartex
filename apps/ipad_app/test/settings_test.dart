import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ipad_app/main.dart';
import 'package:darts_design_system/menu.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:ipad_app/preferences.dart';
import 'package:darts_design_system/personalization.dart';

class MemoryStore implements AppearanceStore {
  String? value;
  bool fail = false;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? next) async {
    if (fail) {
      throw StateError('unavailable');
    }
    value = next;
  }
}

void main() {
  test('Classic board migration and custom rings', () {
    final legacy = original
        .encode()
        .replaceFirst('"version":3', '"version":1')
        .replaceFirst('"singleA"', '"old"');
    expect(decodeAppearance(legacy).board, classicBoard);
    final old = presets['Neon']!.encode().replaceFirst(
      '"version":3',
      '"version":2',
    );
    expect(decodeAppearance(old).board, presets['Neon']!.board);
    expect(original.board.bullseye, original.accent);
    expect(original.board.singleBull, original.secondary);
    const board = (
      singleA: Color(0xff0022aa),
      singleB: Colors.white,
      doubleA: Color(0xff118855),
      doubleB: Color(0xffcc0000),
      tripleA: Color(0xffbb2277),
      tripleB: Color(0xffccaa00),
      singleBull: Color(0xffabcdef),
      bullseye: Color(0xff010203),
    );
    expect(
      decodeAppearance(original.copyWith(board: board).encode())
          .resolve()
          .board,
      board,
    );
  });
  test('Read saved profile after restart and recover invalid data', () async {
    final store = MemoryStore();
    final chosen = presets['Neon']!.copyWith(
      speed: 1.6,
      opacity: .18,
      blur: 28,
      motion: .3,
      glow: .4,
    );
    store.value = chosen.encode();
    expect((await restore(store)).encode(), chosen.encode());
    for (final bad in [
      'invalid',
      '{}',
      chosen.encode().replaceFirst('1.6', '100'),
    ]) {
      store.value = bad;
      expect(await restore(store), original);
    }
  });
  testWidgets('Edit, discard, retry saving, reload and reset', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1180, 820);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    Future<void> start() async {
      final saved = await restore(store);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            initialProvider.overrideWithValue(saved),
            storeProvider.overrideWithValue(store),
          ],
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

    final settings = find.byTooltip('Einstellungen');
    await start();
    await tap(settings);
    await tap(find.text('Polarlicht'));
    expect(
      tester.widget<Dartboard>(find.byType(Dartboard)).arena.board,
      presets['Polarlicht']!.board,
    );
    await tap(find.text('Dartex Original'));
    expect(
      tester.widget<Dartboard>(find.byType(Dartboard)).arena.board,
      dartexBoard,
    );
    for (final preset in presets.values.skip(1)) {
      expect(preset.board, isNot(classicBoard));
      expect(decodeAppearance(preset.encode()).board, preset.board);
    }
    await tap(find.text('Verwerfen'));
    expect(store.value, isNull);
    await tap(settings);
    await tap(find.text('Tageslicht'));
    await tap(find.text('Hauptfarbe'));
    final wheel = find.byKey(const ValueKey('color-wheel'));
    expect(find.byType(TextField), findsNothing);
    await tester.tap(wheel);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(wheel));
    await finger.moveBy(const Offset(35, 0));
    await finger.moveTo(
      tester.getCenter(wheel) + Offset(tester.getSize(wheel).width / 2, 0),
    );
    await finger.up();
    await tester.pumpAndSettle();
    await tap(find.text('Übernehmen'));
    expect(
      tester.getRect(find.text('Game on.')).right,
      lessThan(tester.getRect(find.byType(Dartboard)).left),
    );
    expect(find.text('Testen'), findsNothing);
    await tap(find.byTooltip('Single Bull'));
    await tester.tap(wheel);
    await tester.pumpAndSettle();
    await tap(find.text('Übernehmen'));
    await tap(find.text('Originalscheibe'));
    expect(
      tester.widget<Dartboard>(find.byType(Dartboard)).arena.board,
      classicBoard,
    );
    store.fail = true;
    await tap(find.text('Speichern'));
    expect(find.textContaining('Speichern fehlgeschlagen'), findsOneWidget);
    store.fail = false;
    await tap(find.text('Speichern'));
    await start();
    final theme = Theme.of(tester.element(find.text('DARTEX')));
    expect(theme.brightness, Brightness.light);
    expect(hexColor(theme.colorScheme.primary), 'AE0000');
    await tap(settings);
    await tap(find.text('Zurücksetzen'));
    await tap(find.text('Speichern'));
    expect(store.value, isNull);
    expect(
      Theme.of(tester.element(find.text('DARTEX'))).brightness,
      Brightness.dark,
    );
  });
}

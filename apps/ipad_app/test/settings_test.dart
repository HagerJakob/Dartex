import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ipad_app/main.dart';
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
    await tap(find.text('Testen'));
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

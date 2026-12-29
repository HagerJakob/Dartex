import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tv_app/main.dart';
import 'package:darts_test_utils/darts_test_utils.dart';
import 'package:darts_sync/darts_sync.dart';

void main() {
  test('Reject stale messages, foreign sessions and duplicate cues', () {
    final cursor = Cursor('test');
    expect(cursor.accept(fixture(2)), isTrue);
    expect(cursor.accept(fixture(1)), isFalse);
    const cue = (sessionId: 'test', revision: 2, id: 'one', kind: 'effect');
    expect(cursor.play(cue), isTrue);
    expect(cursor.play(cue), isFalse);
    expect(Cursor('other').accept(fixture(1)), isFalse);
  });
  for (final size in const [
    Size(960, 540),
    Size(1920, 1080),
    Size(3840, 2160),
  ]) {
    testWidgets('Offline start $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: Dartex()));
      await tester.pumpAndSettle();
      expect(find.text('DARTEX'), findsOneWidget);
      expect(find.text('Nicht verbunden'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('TV koppeln'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('TV koppeln'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

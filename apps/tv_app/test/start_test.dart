import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/personalization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tv_app/display_screen.dart';
import 'package:tv_app/display_state.dart';
import 'package:tv_app/main.dart';

void main() {
  test('TV preserves the saved palette and board colors in Eco', () {
    final theme = original
        .copyWith(
          background: const Color(0xff224466),
          accent: const Color(0xffe51593),
          board: classicBoard,
        )
        .resolve();
    final tvTheme = decodeTvAppearance(theme.encode());
    expect(tvTheme.background, theme.background);
    expect(tvTheme.accent, theme.accent);
    expect(tvTheme.board, theme.board);
    expect(tvTheme.textPrimary, theme.textPrimary);
    expect(tvTheme.quality, Quality.eco);
  });
  testWidgets('switches to the match display with scores and checkout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const snapshot = (
      sessionId: 'live',
      revision: 3,
      payload:
          '{"version":3,"phase":"live","mode":"501","active":1,'
          '"players":[{"name":"Alex","points":321,"average":180,"legs":0,"sets":0},'
          '{"name":"Chris","points":40,"average":56,"legs":1,"sets":0}],'
          '"dartCount":3,"board":[83,83,83],"boardPlayer":0,"turn":[],"finish":["D20"]}',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          displaySnapshotProvider.overrideWith((ref) => Stream.value(snapshot)),
        ],
        child: const Dartex(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chris am Wurf'), findsOneWidget);
    expect(find.text('Auf der Scheibe · Alex'), findsOneWidget);
    expect(find.text('T20   T20   T20'), findsOneWidget);
    expect(find.text('D20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('projects a hit from an approved snapshot without scoring it', () {
    const snapshot = (
      sessionId: 'match-1',
      revision: 3,
      payload: '{"version":2,"mode":"501","hits":[83]}',
    );

    final state = DisplayState.tryParse(snapshot);

    expect(state?.mode, '501');
    expect(state?.dartCount, 1);
    expect(state?.lastHit?.label, 'T20');
  });

  test('rejects malformed or out-of-range hit data', () {
    const malformed = (sessionId: 'm', revision: 1, payload: '{}');
    const invalidHit = (
      sessionId: 'm',
      revision: 1,
      payload: '{"version":2,"mode":"501","hits":[103]}',
    );

    expect(DisplayState.tryParse(malformed), isNull);
    expect(DisplayState.tryParse(invalidHit), isNull);
  });

  for (final size in const [
    Size(960, 540),
    Size(1920, 1080),
    Size(3840, 2160),
  ]) {
    testWidgets('TV display fits $size without a connection', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: Dartex()));
      await tester.pumpAndSettle();

      expect(find.text('DARTEX'), findsOneWidget);
      expect(find.text('NICHT VERBUNDEN'), findsOneWidget);
      expect(find.text('--------'), findsOneWidget);
      expect(find.text('KOPPLUNGSCODE'), findsOneWidget);
      expect(
        find.text('TV-Verbindung ist nicht eingerichtet.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Dartscheibe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows a real snapshot hit and highlights its board field', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    addTearDown(tester.view.reset);
    const snapshot = (
      sessionId: 'match-1',
      revision: 1,
      payload: '{"version":2,"mode":"501","hits":[83]}',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          displaySnapshotProvider.overrideWith((ref) => Stream.value(snapshot)),
        ],
        child: const Dartex(),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('501'), findsOneWidget);
    expect(find.text('T20'), findsOneWidget);
    expect(find.textContaining('DART 1'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is HitHighlightPainter,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

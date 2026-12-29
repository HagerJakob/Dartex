import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ipad_app/main.dart';

void main() {
  for (final size in const [Size(375, 667), Size(768, 1024), Size(1180, 820)]) {
    testWidgets('Offline start $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: Dartex()));
      await tester.pumpAndSettle();
      expect(find.text('DARTEX'), findsOneWidget);
      expect(find.text('Nicht verbunden'), findsOneWidget);
      for (final name in [
        'Neues Spiel',
        'Spieler',
        'Turniere',
        'Statistik',
        'Verlauf',
      ]) {
        await tester.ensureVisible(find.text(name));
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        if (name == 'Neues Spiel') {
          await tester.tap(find.text('301'));
          await tester.pumpAndSettle();
          expect(find.textContaining('301 Startpunkten'), findsOneWidget);
          await tester.ensureVisible(find.widgetWithText(TextButton, '1'));
          await tester.tap(find.widgetWithText(TextButton, '1'));
          await tester.pumpAndSettle();
          expect(find.text('Gast 2'), findsNothing);
          await tester.ensureVisible(find.text('Gast 1'));
          await tester.tap(find.text('Gast 1'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(EditableText), 'Alex');
          await tester.tap(find.text('Übernehmen'));
          await tester.pumpAndSettle();
          expect(find.text('Alex'), findsOneWidget);
        }
        if (name == 'Verlauf' || name == 'Statistik') {
          await tester.tap(find.byTooltip('Hauptmenü'));
        } else {
          await tester.ensureVisible(find.text('Zum Hauptmenü'));
          await tester.tap(find.text('Zum Hauptmenü'));
        }
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byTooltip('Einstellungen'));
      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hauptmenü'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TV'));
      await tester.pumpAndSettle();
      expect(find.text('Fernseher koppeln'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'A1B2C3D4');
      await tester.tap(find.text('FERNSEHER KOPPELN'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Code ungültig oder abgelaufen. Bitte neuen Code am TV anzeigen.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

# Phase 0 · 29.12.2026

Windows 11, Flutter Stable 3.47.4, Dart 3.13.3, Git 2.43.0.windows.1, Android SDK 36, Build Tools 36.0.0. Flutter verwendet Android Studio JBR 17.0.6. Auf PATH meldet javac Version 20. Chrome 153 und Edge 151 sind vorhanden. adb und emulator liegen nicht auf PATH. Flutter findet das SDK trotzdem.

Flutter Doctor meldet offene Android-Lizenzen. Keine Zustimmung automatisiert. flutter devices zeigt Windows, Chrome und Edge. flutter emulators nennt Pixel 3a API 34, Pixel 5 API 34 und sprachrechner API 33. Kein TV-AVD und kein angeschlossenes Android-Gerät.

## Ergebnisse

- Workspace-Auflösung erfolgreich. Riverpod 3.5.0 und GoRouter 18.2.1. Die transitiven Pakete material_color_utilities und test_api bleiben bei den auflösbaren Versionen.
- scripts/dev.ps1 check nach Korrektur der UTF-8-Kodierung des Testtexts erfolgreich. 11 Dart-Dateien formatiert, keine Analysebefunde. Sieben Tests bestanden.
- Drei iPad-Größen von 375 × 667 bis 1180 × 820 mit Touch und Dialog. Drei TV-Größen von 960 × 540 bis 3840 × 2160 mit Select und Enter. Ein Cursor-Test für veraltete Revisionen, fremde Sessions und Duplikate.
- Web-Release und Wasm-Probe erfolgreich. Flutter warnt beim Icon-Tree-Shaking vor fehlendem CupertinoIcons-Font. Die Startseiten verwenden Material-Icons. Kein zusätzliches Cupertino-Paket eingebunden.
- Debug-APK gebaut. aapt dump badging bestätigt Dartex, Banner, Leanback-Activity, Leanback-Pflicht und optionalen Touchscreen.
- Manifest und VS-Code-JSON eingelesen. Git-Status und add --dry-run mit pfadbezogener Ausnahme erfolgreich. Besitzer des von der Sandbox initialisierten .git ist CodexSandboxOffline. Windows hat den Besitzerwechsel abgelehnt. Kein Commit und keine globale Änderung.
- Nicht geprüft sind VS-Code-Debugger, Edge-Laufzeit, Safari, Home-Bildschirm, echte Offline-Wiederherstellung, Installation am TV, D-Pad-Hardware, Ambilight, Grafikleistung, Cloud, RLS und Realtime.
- Chrome-Start über flutter run -d chrome --no-pub --no-resident erfolgreich mit Exitcode 0. Keine visuelle Abnahme. Zwei zusätzliche Läufe des laut lokaler Flutter-Hilfe veralteten Testmodus flutter test --platform chrome blieben beim Laden hängen und wurden beendet. Die bestandenen Widget-Tests liefen im normalen Flutter-Testprozess.

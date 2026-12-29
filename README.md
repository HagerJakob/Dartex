# Dartex

Private Darts-Anwendung mit zwei eigenständig startbaren Flutter-Apps. Das iPad steuert lokale Matches; der Google TV zeigt ausschließlich freigegebene Zustände. Phase 6 ergänzt lokale Ergebnisansichten und den Matchverlauf. Spielerprofile, Theme-Anpassung und neun Bot-Schwierigkeitsstufen sind vorhanden. Der Fernseher behält die Startseite aus Phase 0. Konten und echte Gerätekopplung folgen später.

## Aufbau

| Pfad | Aufgabe |
| --- | --- |
| apps/ipad_app | Flutter Web, später auch iPadOS |
| apps/tv_app | Android TV und Google TV, Leanback-Launcher und D-Pad |
| packages/darts_core | Regeln für X01 und Cricket |
| packages/darts_models | Unveränderliche Snapshot-, Ereignis- und Code-Records |
| packages/darts_design_system | Theme, GlassCard, GlassButton, CustomPainter und gemeinsamer Startbildschirm |
| packages/darts_sync | Transportverträge, Konfiguration, Revisions- und Ereignisfilter |
| packages/darts_storage | Lokale Transaktionen, Outbox und Cloud-Vertrag |
| packages/darts_test_utils | Testdaten |
| supabase | migrations, functions und seed als leere Vorbereitung |
| assets | Animationen, Audio, Schriften, Icons und Bilder für spätere Phasen |
| scripts und .vscode | PowerShell, Debugprofile und Aufgaben |
| .github | Reserviert für spätere CI |

Die [Workspace-Entscheidung](docs/architecture/001-workspace.md), das [Synchronisationsprotokoll](docs/architecture/002-sync.md) und die [Offline-Strategie](docs/architecture/003-offline.md) beschreiben die Grenzen. Siehe auch [Design](docs/design/README.md), [Datenbank](docs/database/README.md) und [Prüfprotokoll](docs/development/checks.md).

## Windows und VS Code

Flutter Stable mit Dart 3.13 oder kompatibler neuerer 3.x-Version ins PATH aufnehmen. Git, Chrome und für TV Android Studio mit Android SDK, Platform Tools, Command-line Tools und JDK 17 bereitstellen. In VS Code den gesamten Ordner öffnen und die empfohlenen Flutter- und Dart-Erweiterungen installieren. Keine globale Installation von Paketwerkzeugen erforderlich.

~~~powershell
Set-Location C:\Dartex
flutter doctor -v
flutter devices
flutter emulators
flutter pub get
~~~

Bei offenen Android-Lizenzen mit `flutter doctor --android-licenses` die Bedingungen persönlich prüfen und anschließend Doctor wiederholen. Git kann bei abweichendem Sandbox-Besitzer den Ordner ablehnen. In diesem frisch erzeugten Projekt funktioniert `git -c safe.directory=C:/Dartex status` für einen einzelnen Aufruf. Es wurde keine globale Ausnahme gesetzt.

## Web und iPad

~~~powershell
.\scripts\dev.ps1 web
.\scripts\dev.ps1 buildWeb
~~~

Direkt in apps/ipad_app funktioniert `flutter run -d chrome`. Über das Reglersymbol eine Vorlage auswählen, speichern und unter derselben Adresse neu laden. Zurücksetzen und Speichern stellen Dartex Original wieder her. In Chrome die Größe wechseln, unter Neues Spiel zwischen 501, 301, Cricket und Custom mit 101 bis 1001 Startpunkten wählen und über TV die Kopplungserklärung öffnen. Die Spielerseite zeigt einen Platz je ausgewähltem Spieler, ermöglicht Spieler oder Bots mit neun auswählbaren Botstufen und sortiert die Reihenfolge per Ziehen oder Zufallsbutton. Für einen iPad-Test im eigenen vertrauenswürdigen WLAN aus apps/ipad_app starten.

~~~powershell
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
~~~

In Safari http://LAN-IP-DES-PC:8080 öffnen. Den Entwicklungsserver nur im privaten Netz freigeben, danach mit Strg+C beenden. Beide Orientierungen und Touch prüfen. Für den Installationstest den Inhalt von apps/ipad_app/build/web auf einem vertrauenswürdigen HTTPS-Ursprung bereitstellen und in Safari über Teilen zum Home-Bildschirm hinzufügen. Manifest, Icons und Standalone-Modus sind vorbereitet. Offline-Kaltstart erfordert noch eine explizite Cache- und Update-Strategie einschließlich Renderer, Fonts und Worker. Keine Offline-Garantie.

## Match spielen

Neues Spiel öffnen, Modus und ein bis vier aktive Plätze wählen. Die Reihenfolge kann per Ziehen oder Zufallsbutton festgelegt werden. First to und Best of wählen Sätze und Legs; Double In und Double Out sind je für X01 einstellbar. Bei Best of zeigt die Auswahl die ungerade Serienlänge, während intern die erforderliche Gewinnzahl verwendet wird, zum Beispiel Best of 3 = zwei Siege. Die Matchansicht zeigt die Spielerboxen nebeneinander: Der aktive Spieler wird weich vergrößert, die anderen bleiben kompakt. Darunter erscheinen die drei Würfe groß links und ein verfügbarer Checkout-Vorschlag klar getrennt rechts. Die freigewordene Höhe nutzen die großen Nummerntasten. Nach Match starten jeden Dart einzeln eingeben. Single ist nach jedem Treffer wieder aktiv. Double und Triple gelten für die nächste Zahl. Miss zählt als Fehlwurf. Bull zählt 25 und Bullseye 50 unabhängig vom Multiplikator.

- 501 und 301 starten direkt mit der Punktewertung. Bei Double Out muss der letzte Dart ein Doppel oder Bullseye sein. Ein Rest von eins, ein ungültiges Finish oder ein negativer Rest verwirft die gesamte Aufnahme. Bei Straight Out genügt genau null.
- Bots haben neun benannte Schwierigkeitsstufen. Sie wählen strategische X01-Setups und Finishes beziehungsweise Cricket-Ziele; ihre Würfe werden wie Spielerwürfe durch dieselbe Wertungslogik verarbeitet, einschließlich Double In, Bust und Double Out.
- Nach Bestätigung eines Sieges zeigt Dartex eine Ergebnisübersicht. Abgeschlossene Matches bleiben mit lokal gespeicherten Zeitstempeln im Verlauf verfügbar; abgebrochene Matches erscheinen dort nicht.
- Ergebnisberichte und Statistik werten jeden Dart, Dartpositionen, Feld- und Ringanteile, 100+/140+/180-Aufnahmen, Checkouts, Legs, Sätze und Matchverläufe aus. Die Profilstatistik bietet rollierende 24-Stunden-, 7-, 30- und 365-Tage-Zeiträume sowie Gesamt und aufklappbare direkte Vergleiche mit Bilanz, Averages, Checkouts und jüngsten Begegnungen. Ein Treffer-Kreisdiagramm und eine nach Häufigkeit eingefärbte Dartscheibe visualisieren die Verteilung im aktiven Vorlagenstil. Gäste und Bots bleiben im Matchbericht sichtbar, fließen aber nicht in Profil-Gesamtwerte ein. Die Daten bleiben lokal.
- Cricket zählt Treffer auf 15 bis 20 und Bull. B steht für Bull. Nach drei Treffern ist das Feld geschlossen. Weitere Treffer bringen Punkte, solange mindestens ein Gegner offen ist. Wer alle Felder geschlossen hat und mindestens gleichauf liegt, gewinnt das Leg. Miss auch für ungewertete Felder verwenden.
- Zurücknehmen funktioniert bis zur Bestätigung des Ergebnisses. Das Haussymbol pausiert. Das Stoppsymbol bricht nach Bestätigung ab. Ein gespeichertes Match lässt sich über das Hauptmenü fortsetzen. Immer dieselbe Browseradresse und nur einen Tab verwenden.

Siehe [ADR 005](docs/architecture/005-match.md) zur lokalen Speicherung laufender Matches und [ADR 006](docs/architecture/006-local-match-history.md) zu Abschluss, Zeitstempeln und Verlauf.
Die Berechnungsregeln der Statistik stehen in [ADR 007](docs/architecture/007-statistics.md).

## Spielerprofile

Unter Spieler ein Profil anlegen, optional Foto oder Avatar, Nationalität, Farbe und Favoritenstatus wählen. In Neues Spiel unter Profile einen Namen antippen und einen Platz zuweisen. Ein Tipp auf den zugewiesenen Namen entfernt die Zuordnung für dieses Spiel. Die Zahlen in den Kreisen zeigen die Wurfreihenfolge.

Profile liegen im Browser. Dieselbe Adresse einschließlich Port wiederverwenden. Vor dem Löschen von Website-Daten beachten, dass keine Cloudkopie existiert. Details und Buildbefehle stehen in [ADR 004](docs/architecture/004-profiles.md).

## Google TV

In Android Studio im Device Manager ein Android-TV- oder Google-TV-Profil mit passendem Systemabbild anlegen und starten. Alternativ am eigenen TV Entwickleroptionen und drahtloses Debugging aktivieren, sofern unterstützt. Pairing- und Debug-Port können verschieden sein. Werte vom Gerät verwenden.

~~~powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb pair IP:PAIR_PORT
& $adb connect IP:DEBUG_PORT
& $adb devices
flutter devices
.\scripts\dev.ps1 tv -Device 'GERAETE_ID'
~~~

Alternativ in apps/tv_app `flutter run -d GERAETE_ID`. Für manuelle Installation aus der Wurzel nach Ersetzen der Geräte-ID ausführen.

~~~powershell
.\scripts\dev.ps1 apk
& $adb -s GERAETE_ID install -r apps/tv_app/build/app/outputs/flutter-apk/app-debug.apk
& $adb -s GERAETE_ID shell am start -n at.dartex.tv_app/.MainActivity
& $adb -s GERAETE_ID logcat -s flutter
~~~

Der TV-Launcher ist auf Leanback ausgelegt. Fokus, OK, Zurück, Ränder und Lesbarkeit aus Sitzentfernung prüfen. Debugging am TV danach deaktivieren. Die APK ist ein Entwicklungsbuild. Kein Release-Signing eingerichtet.

## Entwicklung

VS Code bietet F5-Profile für Chrome und TV sowie Dartex Duo für beide mit Android-ID. Breakpoints in der jeweiligen lib/main.dart setzen. Unter Aufgaben die Dartex-Tasks auswählen. Speichern formatiert Dart. PowerShell aus der Wurzel bietet dieselben Aufgaben.

~~~powershell
.\scripts\dev.ps1 format
.\scripts\dev.ps1 analyze
.\scripts\dev.ps1 test
.\scripts\dev.ps1 check
~~~

check löst Pakete auf, prüft Format und Analyse und testet Module mit test-Ordner. In einem einzelnen App-Ordner reicht `flutter test`. Die Plattformgrafiken sind eingecheckt, eine optionale Neugenerierung über scripts/branding.py benötigt Python, Pillow und Arial Bold unter Windows.

## Konfiguration und Stand

Die Startskripte `scripts/dev.ps1 web` und `scripts/dev.ps1 buildWeb` lesen `SUPABASE_URL` und `SUPABASE_PUBLISHABLE_KEY` aus der ignorierten `.env` im Projekt-Root und übergeben sie als Dart-Defines. Beim Start initialisiert die iPad-App damit den Supabase-Client. Das baut noch keine Realtime-Verbindung auf; TV-Kopplung und Netzwerktransport folgen später. Nur öffentliche Clientwerte eintragen, niemals Service-Role- oder Secret-Keys.

Verwendet werden Flutter, Dart Pub Workspaces, Riverpod, GoRouter, flutter_test und flutter_lints. Die Auflösung steht in pubspec.lock. Spielerprofile und Matches verwenden Drift und SQLite; das Match-Schema ist Version 3. Supabase mit Auth, PostgreSQL und Realtime folgt mit der Kopplung. Rive und Lottie folgen bei Bedarf. Der aktuelle Start benötigt keinen Account und keinen Backend-Dienst.

Optional .env.example in eine ignorierte .env im Root kopieren. Nur SUPABASE_URL und SUPABASE_PUBLISHABLE_KEY setzen. Aus apps/ipad_app lässt sich mit `flutter run -d chrome --dart-define-from-file=../../.env` die Build-Konfiguration bereitstellen. CloudConfig.fromEnvironment liest diese Werte bei späterer Integration. Build-Parameter sind öffentlich. Niemals Service-Role, Secret Keys oder Passwörter eintragen. Es gibt noch keine Netzwerkverbindung und keine bereitgestellte Infrastruktur.

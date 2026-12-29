# Dartex

Private Darts-Anwendung mit zwei eigenständig startbaren Flutter-Apps. Das iPad wird das Spiel steuern. Der Google TV zeigt ausschließlich freigegebene Zustände. Phase 2 ergänzt den Design-Editor mit lokaler Speicherung über shared_preferences. Die App bietet ein responsives iPad-Hauptmenü mit Modusvorschau und einer Erklärung zur künftigen TV-Kopplung. Der Fernseher behält die Startseite aus Phase 0. Es gibt noch keine Eingabe, Konten, Spieldaten oder echte Gerätekopplung.

## Aufbau

| Pfad | Aufgabe |
| --- | --- |
| apps/ipad_app | Flutter Web, später auch iPadOS |
| apps/tv_app | Android TV und Google TV, Leanback-Launcher und D-Pad |
| packages/darts_core | Schnittstelle für plattformunabhängige Regeln |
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

Direkt in apps/ipad_app funktioniert `flutter run -d chrome`. Über das Reglersymbol eine Vorlage auswählen, speichern und unter derselben Adresse neu laden. Zurücksetzen und Speichern stellen Dartex Original wieder her. In Chrome die Größe wechseln, unter Neues Spiel zwischen 501, 301 und Cricket wechseln und über TV die Kopplungserklärung öffnen. Für einen iPad-Test im eigenen vertrauenswürdigen WLAN aus apps/ipad_app starten.

~~~powershell
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
~~~

In Safari http://LAN-IP-DES-PC:8080 öffnen. Den Entwicklungsserver nur im privaten Netz freigeben, danach mit Strg+C beenden. Beide Orientierungen und Touch prüfen. Für den Installationstest den Inhalt von apps/ipad_app/build/web auf einem vertrauenswürdigen HTTPS-Ursprung bereitstellen und in Safari über Teilen zum Home-Bildschirm hinzufügen. Manifest, Icons und Standalone-Modus sind vorbereitet. Offline-Kaltstart erfordert noch eine explizite Cache- und Update-Strategie einschließlich Renderer, Fonts und Worker. Keine Offline-Garantie.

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

Verwendet werden Flutter, Dart Pub Workspaces, Riverpod, GoRouter, flutter_test und flutter_lints. Die Auflösung steht in pubspec.lock. Freezed und json_serializable folgen mit persistenten Modellen, Drift mit dem ersten lokalen Repository, Supabase mit Auth, PostgreSQL und Realtime mit der Kopplung. Rive und Lottie folgen bei Bedarf. Der aktuelle Start benötigt keinen Account und keinen Backend-Dienst.

Optional .env.example in eine ignorierte .env im Root kopieren. Nur SUPABASE_URL und SUPABASE_PUBLISHABLE_KEY setzen. Aus apps/ipad_app lässt sich mit `flutter run -d chrome --dart-define-from-file=../../.env` die Build-Konfiguration bereitstellen. CloudConfig.fromEnvironment liest diese Werte bei späterer Integration. Build-Parameter sind öffentlich. Niemals Service-Role, Secret Keys oder Passwörter eintragen. Es gibt noch keine Netzwerkverbindung und keine bereitgestellte Infrastruktur.

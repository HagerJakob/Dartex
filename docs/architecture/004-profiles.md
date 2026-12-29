# ADR 004 · Lokale Spielerprofile

Angenommen in Phase 3. Das Web-Frontend öffnet Drift erst beim Aufruf von Spieler oder Neues Spiel. PlayerStore trennt die Widgets vom SQL-Zugriff. Die Verbindung lebt im ProviderScope. Auf dem TV wird keine Datenbank geöffnet.

SQLite enthält eine Tabelle players mit id als Text-Primärschlüssel und profile als versioniertes JSON-Dokument. Die UUID bleibt bei Namensänderungen erhalten und ist der Bezugspunkt für spätere Statistiken. Name, Spitzname, ISO-Ländercode, ARGB-Farbe, Avatarindex, optionales PNG und Favorit gehören zum Profil. Gäste erscheinen nur im aktuellen Spielentwurf. Löschen entfernt den aktuellen Profildatensatz. Vor dem ersten persistenten Match ist der Umgang mit historischen Anzeigenamen zu regeln.

Das Dokumentmodell eignet sich für kleine private Kader. Für große Datenmengen Bilder auslagern und Suche indexieren. Änderungen werden je Profil als einzelnes SQL-Statement geschrieben. Die Anzeige lädt nach Änderungen neu. Ohne persistenten Speicher bleiben Gäste nutzbar. Bei unsafeIndexedDb nur einen Tab für Änderungen verwenden. Die Browserdaten sind an die Adresse einschließlich Port gebunden. Das Löschen von Website-Daten kann Profile unwiederbringlich entfernen.

## Erneuerung der Build-Dateien

Im Verzeichnis packages/darts_models nach Änderungen am Profil dart run build_runner build ausführen. Die generierten Dart-Dateien gehören ins Repository. In packages/darts_storage wird der Web-Worker mit dem aufgelösten Drift erzeugt.

~~~powershell
New-Item -ItemType Directory -Force build
dart compile js -O2 --no-source-maps tool/worker.dart -o build/drift_worker.js
Copy-Item build/drift_worker.js ../../apps/ipad_app/web/drift_worker.js
~~~

Die Datei sqlite3.wasm stammt aus [sqlite3.dart 3.9.4](https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.9.4/sqlite3.wasm). Bei Versionsänderungen die passende WASM-Datei erneuern, den Worker neu bauen und persistente Browserdaten mit einer Testdatenbank prüfen. Der Server muss application/wasm und JavaScript korrekt ausliefern.

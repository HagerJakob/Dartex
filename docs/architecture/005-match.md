# ADR 005 · Lokale Matches

Angenommen in Phase 4. Die App startet mit genau einem aktiven Match je Browser-Datenbank. Der Controller verwendet MatchLog in darts_core. Die TV-App bleibt unabhängig. Die Datenbank kennt nur Snapshot, Kennung, Revision und Status.

Das versionierte Dokument enthält Modus, Gewinnlegs, Abschlussregel, Teilnehmer in Wurfreihenfolge und die vollständige Wurfliste. Die Dart-Codierung ist viermal der Feldwert plus Multiplikator. Eine Null als Feld mit Faktor eins ist ein Fehlwurf. Ein Treffer wird nur direkt nach einer gültigen Revision angehängt. Eine Rücknahme entfernt den letzten Eintrag und erhöht ebenfalls die Revision. Beim Wiederaufbau werden Punkte und Legs aus dem Protokoll berechnet. Das kostet linear Zeit je Wiederaufbau und vermeidet eine separate Umkehrlogik für Busts und Legwechsel.

Spieler-IDs und damalige Namen sind Teil des Matches. Profilbilder werden ausgelassen. Löschen oder Ändern eines Profils verändert keine gespeicherten Spielstände. Gastkennungen gelten nur innerhalb ihres Matches.

SQLite-Version 2 ergänzt matches und match_outbox, ohne players zu ersetzen. Der eindeutige Teilindex beschränkt aktive Matches. Die Transaktion prüft die erwartete Revision und schreibt den vollständigen Zustand sowie einen Verweis auf die neueste ausstehende Revision. Veraltete Schreibvorgänge werden abgelehnt. Nach Fehlern wird kein unbestätigter Wurf angezeigt. Das Abschließen oder Abbrechen beendet die Fortsetzbarkeit. Die lokale Verlaufsansicht wird in ADR 006 ergänzt; die Verarbeitung der Warteschlange folgt später. Bei Browsern mit unsicherem IndexedDB-Mehrfachzugriff nur einen Tab verwenden.

Beim Web-Start müssen die Anwendungsdateien geladen werden. Ohne Netzwerk kann eine bereits geladene App lokal schreiben, ein Offline-Kaltstart ist nicht garantiert. Für die spätere Synchronisation nur ausdrücklich freigegebene Darstellungsdaten senden.

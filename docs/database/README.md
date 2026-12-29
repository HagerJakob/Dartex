# Lokaler Matchspeicher

Die iPad-App speichert Profile und Matches lokal mit Drift und SQLite. Match-Schema-Version 3 ergänzt für neue Matches `started_at` und `finished_at` als UTC-Epoch-Millisekunden. Bestehende Version-2-Zeilen behalten nullable Zeitstempel, weil ihre tatsächlichen Zeiten nicht rekonstruierbar sind. Der Verlauf zeigt nur abgeschlossene Matches; abgebrochene Datensätze bleiben vom Ergebnisverlauf ausgeschlossen. Details stehen in [ADR 006](../architecture/006-local-match-history.md).

## Geplantes PostgreSQL-Schema

Supabase Auth liefert die Identität für beide Geräte. profiles referenziert auth.users. matches hat owner_id und aktuelle Revision. match_snapshots erhält einen eindeutigen Schlüssel aus match_id und revision. display_sessions bindet Controller, Display, Status, expires_at und Match. pairing_codes enthält nur serverseitig prüfbare Codewerte, Ablauf und consumed_at. device_preferences speichert versionierte Profile. Visuelle Effekte bleiben flüchtig.

Vor Freigabe RLS für alle exponierten Tabellen aktivieren und Rechte standardmäßig entziehen. Nur Eigentümer dürfen Matches lesen und schreiben. Für TVs einen eingeschränkten Snapshot-Endpunkt mit Prüfung der aktiven Session vorsehen. Keine allgemeine Leseberechtigung auf Matches. Kopplung über geschützte Funktion mit Rate-Limit, kein direkter Clientzugriff auf Codes.

Auf realtime.messages SELECT nur für zugeordnete Empfänger und INSERT nur für den Controller des konkreten Topics erlauben. Öffentliche Kanäle deaktivieren. Bei Widerruf Kanal schließen und Session wechseln. Vor Einsatz Negativtests für fremde IDs, abgelaufene Codes, parallele Einlösung und TV-Schreibversuche durchführen. Noch keine Migration oder aktive Policy.

## Supabase-Baseline

Die Sicherheitsbaseline liegt in `supabase/migrations/20261229160000_sync_security_baseline.sql`. Sie enthält Eigentümer-RLS, atomare Revisionsprüfung über RPC und getrennte Realtime-Rechte: Session-Teilnehmer können ein privates Topic betreten, nur der Controller sendet. Der TV kann keine Match-Snapshots schreiben. Die Migration wurde auf das verbundene Supabase-Projekt angewendet.

Vor Anwendung im Dashboard Anonymous Sign-Ins aktivieren. Anonyme Supabase-Nutzer laufen unter der Rolle `authenticated`; RLS bleibt deshalb zwingend. Für Realtime `Allow public access to channels` deaktivieren. Die App muss später private Channels (`private: true`) verwenden. Kopplungsfunktion und UI sind noch nicht implementiert.

Wenn die `.env`-Konfiguration vorhanden ist, initialisiert die iPad-App den Supabase-Client und versucht danach im Hintergrund eine anonyme Anmeldung. Dieser Versuch blockiert den lokalen Spielstart nicht. Bis eine permanente Anmeldemethode verknüpft wird, kann ein anonymer Account nach Abmeldung oder gelöschten Browserdaten nicht wiederhergestellt werden.

# Geplantes PostgreSQL-Schema

Supabase Auth liefert die Identität für beide Geräte. profiles referenziert auth.users. matches hat owner_id und aktuelle Revision. match_snapshots erhält einen eindeutigen Schlüssel aus match_id und revision. display_sessions bindet Controller, Display, Status, expires_at und Match. pairing_codes enthält nur serverseitig prüfbare Codewerte, Ablauf und consumed_at. device_preferences speichert versionierte Profile. Visuelle Effekte bleiben flüchtig.

Vor Freigabe RLS für alle exponierten Tabellen aktivieren und Rechte standardmäßig entziehen. Nur Eigentümer dürfen Matches lesen und schreiben. Für TVs einen eingeschränkten Snapshot-Endpunkt mit Prüfung der aktiven Session vorsehen. Keine allgemeine Leseberechtigung auf Matches. Kopplung über geschützte Funktion mit Rate-Limit, kein direkter Clientzugriff auf Codes.

Auf realtime.messages SELECT nur für zugeordnete Empfänger und INSERT nur für den Controller des konkreten Topics erlauben. Öffentliche Kanäle deaktivieren. Bei Widerruf Kanal schließen und Session wechseln. Vor Einsatz Negativtests für fremde IDs, abgelaufene Codes, parallele Einlösung und TV-Schreibversuche durchführen. Noch keine Migration oder aktive Policy.

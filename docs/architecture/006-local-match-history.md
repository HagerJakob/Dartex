# ADR 006 · Lokaler Matchabschluss und Verlauf

Angenommen in Phase 6. Matches bleiben lokal und unabhängig von Supabase. `MatchStore` stellt abgeschlossene Snapshots samt Start- und Endzeit bereit. Die iPad-App bestätigt einen Matchsieg atomar, öffnet anschließend die Ergebnisansicht und bietet den Verlauf abgeschlossener Matches an. Abgebrochene Matches werden gespeichert, aber nicht als abgeschlossene Ergebnisse angezeigt.

Die Drift-Datenbank wird auf Schema-Version 3 migriert. `started_at` und `finished_at` sind UTC-Epoch-Millisekunden und nullable, damit bestehende Version-2-Datensätze erhalten bleiben, ohne unbekannte Zeiten zu erfinden. Neue Matches erhalten `started_at` beim ersten Commit. Beim Abschluss oder Abbruch wird `finished_at` in derselben Transaktion wie Status, Snapshot und Outbox-Revision geschrieben.

Der Verlauf fragt ausschließlich Status `completed` ab und sortiert neueste bekannte Abschlusszeiten zuerst. Datensätze ohne Zeitstempel erscheinen danach mit „Datum unbekannt“. Die Details rekonstruieren Regeln, Spielerwerte und Ergebnis aus dem gespeicherten Snapshot. Es gibt keine Cloudkopie und keine Synchronisation; beides bleibt eine spätere, separat zu entscheidende Phase.

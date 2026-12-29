# Verbindliche Regeln für Dartex

- Vor Änderungen README und betroffene ADRs lesen. Bestehende Nutzerarbeit erhalten. Entscheidungen mit Auswirkungen auf mehrere Module als ADR dokumentieren.
- Deutsch für Nutzertexte und Doku, englische Bezeichner in Dart. Null Safety, strikte Analyse, dart format, kleine nachvollziehbare Änderungen. Keine generierten Dateien manuell pflegen.
- Genau ein Pub Workspace und Root-Lockfile. Abhängigkeiten erst bei konkretem Einsatz aufnehmen. Keine zyklischen Imports und keine direkten Imports aus fremden src-Verzeichnissen.
- Nur das iPad schreibt den Spielzustand. darts_core bleibt reines Dart ohne Netzwerk und UI. Der TV kennt nur freigegebene Snapshots und Effekte. Keine Demo-Verbindung vortäuschen.
- Riverpod für Injection und Lifecycle, GoRouter pro App. Fehler an der Systemgrenze zentral erfassen. Nutzerfehler verständlich anzeigen. Keine Secrets, Codes oder personenbezogenen Daten loggen.
- Eingaben zuerst lokal atomar sichern. Netzwerk darf den Spielablauf nie blockieren. Zustandsrevision, Idempotenz und Wiederanlauf testen.
- Nur öffentliche Clientkonfiguration. Auth und RLS vor Cloudzugriff testen. Keine kostenpflichtigen Ressourcen, Veröffentlichungen oder externe Übertragungen ohne Freigabe.
- Farben und Effekte über Arena und Metrics. Keine fest verdrahteten Widgetfarben. Touch, Tastatur, D-Pad, Kontrast, Textskalierung und Bewegungsreduktion berücksichtigen. Keine verschachtelten Blur-Filter. TV standardmäßig Eco.
- Neue Logik mit Unit-Tests, neue Screens mit Widget-Tests absichern. Vor Abschluss scripts/dev.ps1 format und scripts/dev.ps1 check ausführen. Plattformänderungen zusätzlich bauen. Ungeprüfte Geräte, Grenzen und offene Fehler ausdrücklich dokumentieren.

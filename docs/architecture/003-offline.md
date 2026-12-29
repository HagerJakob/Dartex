# ADR 003 · Lokale Bestätigung

Angenommen. Drift mit SQLite auf Android und Drift WasmDatabase mit Worker und WASM im Web ist geplant. Vor Einführung Safari-Speichermodus, verfügbare Persistenz, MIME application/wasm, Worker- und Header-Anforderungen auf dem Zielgerät prüfen. Browserdaten können gelöscht werden. Für dauerhafte Sicherung Export und Cloud-Backup einplanen.

Beim Start letzten lokalen Snapshot laden. Eingaben serialisieren und nur nach atomarem Commit von Zustand und Outbox bestätigen. Bei lokalem Schreibfehler Eingabe erhalten und Wiederholung anbieten. Kein Warten auf TV oder Netzwerk. Ein Hintergrundprozess lädt aufsteigend hoch und quittiert exakt die gespeicherte Revision. Abstürze vor Quittung erlauben Wiederholung. Gleiche Revision mit abweichenden Daten sperrt Cloud-Upload bis zur expliziten Auflösung. Lokalen Verlauf behalten. Nur ein aktiver Schreiber pro Match, auch bei mehreren Browser-Tabs.

Für persistierte Modelle Freezed und json_serializable mit Schema-Version und Migrationstests einführen. Die heutigen unveränderlichen Records tragen nur undurchsichtige Nutzdaten. LocalStore und RemoteStore sind noch Verträge.

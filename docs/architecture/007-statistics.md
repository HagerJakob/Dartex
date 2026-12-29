# ADR 007 · Lokale Match- und Spielerstatistik

Angenommen in Phase 7. Abgeschlossene Match-Snapshots und ihre UTC-Abschlusszeiten bleiben die einzige Datenquelle. Statistiken werden aus der gespeicherten Wurfreihenfolge rekonstruiert und nicht separat persistiert. Dadurch bleiben lokale Daten konsistent, und bestehende Snapshots benötigen keine Datenbankmigration.

`darts_core` hält je Wurf die Wertung, Wurfposition, Aufnahme, Bust- und Legabschlussinformationen im berechneten Score bereit. Ein Bust setzt die Punkte aller drei Würfe dieser Aufnahme für Positionsdurchschnitte und Aufnahmen auf null; die geworfenen Felder bleiben in der Trefferverteilung enthalten. Der 3-Dart-Average ist gewertete Punkte geteilt durch Darts mal drei. Die Positionsdurchschnitte teilen die gewerteten Punkte an dieser Position durch die dort geworfenen Darts.

Eine Checkout-Chance entsteht einmal je Aufnahme, sobald ein legaler Finish-Vorschlag mit den verbleibenden Darts möglich ist. Sie zählt als erfolgreich, wenn in derselben Aufnahme das Leg gewonnen wird. Cricket erzeugt keine Checkout-Chancen. Feldanteile schließen Miss als eigenes Feld ein; Ringanteile unterscheiden Miss, Single, Double, Triple, Bull und Bullseye.

Matchberichte zeigen alle Teilnehmer einschließlich Gäste und Bots. Die globale Statistik listet nur aktuell gespeicherte Spielerprofile und vergleicht deren stabile IDs aus Match-Snapshots. Zeiträume sind rollierende letzte 24 Stunden, 7, 30 oder 365 Tage sowie Gesamt. Matches ohne bekannten Abschlusszeitpunkt bleiben in Gesamt enthalten, können aber keinem rollierenden Zeitraum zuverlässig zugeordnet werden. Direkte Vergleiche berücksichtigen nur Matches, in denen beide Profile mitgespielt haben.

Alle Daten und Berechnungen bleiben lokal auf dem iPad. Es gibt keine Übertragung, Cloudabhängigkeit oder Änderung am TV-Vertrag.

# Designvertrag

Arena ist die ThemeExtension für Ghost White #FEFFFA, Deep Navy #092742 und Burnt Orange #D23A00. Metrics bündelt Größen und Bewegung. Ein Farbseed liefert zusätzliche Material-Rollen. ink prüft nominalen Kontrast auf einfarbigen Flächen und wählt bei Bedarf Schwarz oder Weiß. Transparente Verläufe und Fokuszustände zusätzlich am Gerät prüfen.

## Phase 2 · Design auf dem iPad

SettingsPage hält einen eigenen Entwurf. Eine lokale Theme-Grenze zeigt Änderungen sofort, der Riverpod-Notifier übernimmt sie nach erfolgreichem Schreiben. Vorlagen ändern den gesamten Entwurf. Helligkeit und Schrift werden aus der Hintergrundfarbe abgeleitet. Zurücksetzen lädt Dartex Original als Entwurf, Speichern entfernt dann die lokale Auswahl. Die TV-App behält ihr eigenes Design.

AppearanceStore kapselt shared_preferences für eine versionierte JSON-Zeichenfolge mit dem Schlüssel dartex.ipad.appearance. Dieses kleine Profil ist unabhängig von der späteren Match-Datenbank. Ungültige Werte fallen beim Start auf das Original zurück. Bei einem Schreibfehler bleibt die Ansicht für einen erneuten Versuch geöffnet. Der Browser bindet die Daten an Protokoll, Host und Port. Keine Cloud-Synchronisation.

Eco deaktiviert Blur. Standard und High begrenzen ihn auf 16 und 32. Nur eine Glasschicht verwenden. motion auf null reduziert die Dauer der eigenen Übergänge. Systemvorgaben für reduzierte Bewegung auch bei künftigen Effekten beachten. TV mit sicheren Rändern, gut sichtbarem Fokus und separater Effektfläche planen.

Vorhanden sind GlassCard, GlassButton und das Board per CustomPainter. Später folgen GlassPanel, GlassIconButton, GlassTextField, GlassDialog, GlassBottomSheet, GlassNavigationBar, GlassSidebar, GlassDropdown und GlassSegmentedControl. Für Spiel und Auswertung sind AnimatedCounter, AnimatedScore, StatCard, PlayerCard und ScoreCard vorgesehen. Für Rückmeldungen folgen StatusIndicator, ConnectionIndicator, LoadingIndicator, EmptyState und ErrorState. Rive und Lottie erst mit konkreten Assets einbinden.

## iPad-Menü und Matchsetup

Das Hauptmenü führt in die Matchkonfiguration sowie zu Spielerprofilen, Turnieren, Statistik, Verlauf und Einstellungen. Profile und laufende Matches werden lokal gespeichert. Das Setup bietet 301, 501, Cricket und einen X01-Customstart von 101 bis 1001. Spielplätze lassen sich mit Profilen, Gästen oder Bots belegen und per Ziehen beziehungsweise Zufallsbutton ordnen. First to und Best of steuern Legs und Sätze; bei Best of ist die dargestellte Serienlänge ungerade, die Matchlogik verwendet die dazugehörige Gewinnzahl.

## Match und Bots

Die iPad-Matchansicht priorisiert die Dart-Eingabe. Spielerboxen stehen horizontal; der aktive Platz wird animiert hervorgehoben. Die drei Würfe stehen links, ein möglicher Checkout erscheint rechts. Neun Botstufen unterscheiden sich in ihrer Trefferwahrscheinlichkeit und erzeugen Ring- beziehungsweise Nachbarfeldfehler. Botwürfe laufen durch dieselbe X01- und Cricket-Wertung wie menschliche Würfe.

## Matchstatistik

Der Ergebnisbericht zeigt die Statistiken aller Matchteilnehmer. Die Profilstatistik wählt Spieler über horizontale Profilkarten mit Avatar und aktiver Hervorhebung aus. Sie filtert nach rollierenden Zeiträumen oder Gesamt und ergänzt Kennzahlenkarten, Average je Dartposition, Average-Verlauf, ein Ringdiagramm für Trefferarten sowie eine farblich nach Häufigkeit gewichtete Dartscheibe. Die Scheibenfarben folgen `Arena.board`; Heat-Highlights verwenden den Theme-Akzent. Aufklappbare direkte Vergleiche zeigen Match-, Leg- und Satzbilanz, 3-Dart- und Dartpositions-Averages, Checkout-Quoten, Scoring-Aufnahmen und die jüngsten Begegnungen. Diagramme besitzen lesbare Werte und Semantikbeschreibungen. Sämtliche Matchdaten bleiben lokal; Berechnungsregeln und Bust-/Checkout-Semantik stehen in [ADR 007](../architecture/007-statistics.md).

## Dartscheibe

BoardColors enthält zwei alternierende Farben je Single-, Double- und Triple-Bereich sowie Single Bull und Bullseye. A beginnt bei der 20. Dartex Original verwendet Navy, Ghost White und Burnt Orange. Originalscheibe setzt nur die acht Scheibenfarben auf die klassischen Farben. Profilversion 3 liest Version 1 mit klassischen Farben und Version 2 mit Double B für das Single Bull und Double A für das Bullseye. Hauptmenü und Vorschau zeigen die Scheibe statisch. Die Übertragung an den TV ist noch offen.
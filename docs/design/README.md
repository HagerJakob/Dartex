# Designvertrag

Arena ist die ThemeExtension für Ghost White #FEFFFA, Deep Navy #092742 und Burnt Orange #D23A00. Metrics bündelt Größen und Bewegung. Ein Farbseed liefert zusätzliche Material-Rollen. ink prüft nominalen Kontrast auf einfarbigen Flächen und wählt bei Bedarf Schwarz oder Weiß. Transparente Verläufe und Fokuszustände zusätzlich am Gerät prüfen.

## Phase 2 · Design auf dem iPad

SettingsPage hält einen eigenen Entwurf. Eine lokale Theme-Grenze zeigt Änderungen sofort, der Riverpod-Notifier übernimmt sie nach erfolgreichem Schreiben. Vorlagen ändern den gesamten Entwurf. Helligkeit und Schrift werden aus der Hintergrundfarbe abgeleitet. Zurücksetzen lädt Dartex Original als Entwurf, Speichern entfernt dann die lokale Auswahl. Die TV-App behält ihr eigenes Design.

AppearanceStore kapselt shared_preferences für eine versionierte JSON-Zeichenfolge mit dem Schlüssel dartex.ipad.appearance. Dieses kleine Profil ist unabhängig von der späteren Match-Datenbank. Ungültige Werte fallen beim Start auf das Original zurück. Bei einem Schreibfehler bleibt die Ansicht für einen erneuten Versuch geöffnet. Der Browser bindet die Daten an Protokoll, Host und Port. Keine Cloud-Synchronisation.

Eco deaktiviert Blur. Standard und High begrenzen ihn auf 16 und 32. Nur eine Glasschicht verwenden. motion auf null reduziert die Dauer der eigenen Übergänge. Systemvorgaben für reduzierte Bewegung auch bei künftigen Effekten beachten. TV mit sicheren Rändern, gut sichtbarem Fokus und separater Effektfläche planen.

Vorhanden sind GlassCard, GlassButton und das Board per CustomPainter. Später folgen GlassPanel, GlassIconButton, GlassTextField, GlassDialog, GlassBottomSheet, GlassNavigationBar, GlassSidebar, GlassDropdown und GlassSegmentedControl. Für Spiel und Auswertung sind AnimatedCounter, AnimatedScore, StatCard, PlayerCard und ScoreCard vorgesehen. Für Rückmeldungen folgen StatusIndicator, ConnectionIndicator, LoadingIndicator, EmptyState und ErrorState. Rive und Lottie erst mit konkreten Assets einbinden.

## Phase 1 · Hauptmenü

Auf dem iPad führt die Hauptaktion zur Modusvorschau. Die Auswahl gilt für die aktuelle Ansicht. Vier GlassTile-Schaltflächen führen zu Spielerprofilen, Turnieren, Statistik und Verlauf. Ab 780 verfügbaren Pixeln stehen alle vier nebeneinander, darunter zwei oder eine. Einstellungen und TV sind über die Kopfzeile erreichbar. Alle Unterseiten sind GoRouter-Routen. Die gezeichnete Scheibe TargetArt ist rein dekorativ. Die angezeigten Modi und Funktionsbereiche sind Vorschläge ohne Spiellogik oder Speicherung.

Die Spielvorschau enthält vier temporäre Gastplätze. Antippen eines Kreises fügt einen Gast am Ende der Reihenfolge hinzu oder entfernt ihn. Mindestens ein Platz bleibt aktiv. Namen lassen sich für die Dauer der Ansicht ändern. Der Modus wird über eine gemeinsame Leiste gewählt. Die klassische Scheibe verwendet BoardPalette und dient nur der Illustration.

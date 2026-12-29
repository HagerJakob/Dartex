# ADR 002 · Autorität und Transport

Angenommen. Nur der Controller wendet Eingaben an. Der TV fordert nach Anmeldung einen serverseitig erzeugten Einmalcode an. Der Dienst erzeugt eine zufällige Session-UUID, bindet sie an das Display und gibt den Code kurzzeitig aus. Vorschlag für die Gültigkeit sind zwei Minuten. Die Einlösung prüft Ablauf, Versuchsgrenze, Empfänger und einmalige Verwendung atomar. Ein Code ist kein Kanalzugang.

Supabase Realtime wird der erste Adapter für DisplayTransport und ControllerTransport. Private Topics display:<uuid> werden über Mitgliedschaft autorisiert. Der TV darf nur empfangen. WebSocket oder Cast können dieselben Verträge implementieren.

Nach Verbindungsverlust mit wachsendem Abstand, Zufallsanteil und Obergrenze neu anmelden, Berechtigung erneut prüfen, Kanal abonnieren, währenddessen Nachrichten puffern und vollständigen Zustand laden. Nur neuere Revisionen übernehmen. Pro Session einen Cursor verwenden. Effekte folgen ihrem Snapshot mit stabiler ID und Revision. Frühe Effekte kurz puffern, alte oder doppelte verwerfen. Ein fehlender Effekt ist tolerierbar. Der TV berechnet daraus keinen Spielstand. Beim Sessionwechsel Abos schließen und Puffer leeren.

Die Flutter-Apps verwenden nun den Supabase-Adapter. Der TV fordert einen kurzlebigen Code an und zeigt ihn bis zur erfolgreichen Kopplung an. Der iPad-Controller löst den Code ein und speichert die Display-Session lokal. Private Realtime-Kanäle übertragen nur freigegebene Match-Snapshots; nach Subscription lädt der TV zusätzlich den letzten Snapshot per RPC. Die lokale Match-Eingabe wartet nicht auf Uploads.

## Supabase-Baseline

Die iPad-App überträgt das gespeicherte Design über den privaten Display-Kanal. Match-Snapshots enthalten dieselbe Designkonfiguration, damit der TV sie beim Matchstart und beim Laden eines gespeicherten Anzeigestands übernehmen kann. Der TV löst die Farben mit dem gemeinsamen Designsystem auf und verwendet Eco für die Darstellung.

Für den Spielmodus sendet das iPad eine eigene Anzeigeprojektion (Version 3). Sie enthält die berechneten Spielerwerte, die aktive Aufnahme, den Finish-Vorschlag und die Treffer der zuletzt begonnenen Aufnahme. Die Scheibe bleibt nach einem Spielerwechsel auf der gerade abgeschlossenen Aufnahme, bis der nächste Dart eingegeben wird. Nur die Feldposition ist bekannt. Die TV-Grafik verteilt wiederholte Treffer im selben Feld sichtbar. Abschluss und Abbruch beenden die Spielansicht. Ältere Snapshots bleiben als einfache Trefferanzeige lesbar.

Die vorbereitete Migration `supabase/migrations/20261229160000_sync_security_baseline.sql` speichert Match-Snapshots mit Eigentümer, Revision und Status. `commit_match_snapshot` prüft den Eigentümer, die erwartete Folge-Revision und idempotente Wiederholungen atomar. Direkte Schreibrechte auf `matches` bleiben entzogen.

Eine Display-Session ist an getrennte Controller- und Display-Auth-IDs gebunden. Private Topics heißen `display:<session-uuid>`. Teilnehmer dürfen dem Topic beitreten; nur der Controller darf Broadcasts senden. Die Migration `20261229200000_tv_pairing.sql` ergänzt Codeausgabe, Einlösung, Ablauf, Rate-Limit und Display-RPCs. Sie muss im Supabase-Projekt separat angewendet werden. Vor produktivem Einsatz bleiben serverseitige Negativtests für fremde IDs, abgelaufene Sessions, RLS und TV-Schreibversuche erforderlich.

Die TV-App bleibt eine reine Projektion. Sie zeigt die Dartscheibe dauerhaft und hebt den letzten Wurf aus dem freigegebenen Snapshot zeitlich begrenzt hervor. Sie verändert keinen Spielzustand und berechnet keine Punkte. Vor der Migration oder ohne Backend-Verbindung bleibt sie getrennt und zeigt keinen Beispielsnapshot.

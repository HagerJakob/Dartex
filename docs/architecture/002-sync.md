# ADR 002 · Autorität und Transport

Angenommen. Nur der Controller wendet Eingaben an. Der TV fordert nach Anmeldung einen serverseitig erzeugten Einmalcode an. Der Dienst erzeugt eine zufällige Session-UUID, bindet sie an das Display und gibt den Code kurzzeitig aus. Vorschlag für die Gültigkeit sind zwei Minuten. Die Einlösung prüft Ablauf, Versuchsgrenze, Empfänger und einmalige Verwendung atomar. Ein Code ist kein Kanalzugang.

Supabase Realtime wird der erste Adapter für DisplayTransport und ControllerTransport. Private Topics display:<uuid> werden über Mitgliedschaft autorisiert. Der TV darf nur empfangen. WebSocket oder Cast können dieselben Verträge implementieren.

Nach Verbindungsverlust mit wachsendem Abstand, Zufallsanteil und Obergrenze neu anmelden, Berechtigung erneut prüfen, Kanal abonnieren, währenddessen Nachrichten puffern und vollständigen Zustand laden. Nur neuere Revisionen übernehmen. Pro Session einen Cursor verwenden. Effekte folgen ihrem Snapshot mit stabiler ID und Revision. Frühe Effekte kurz puffern, alte oder doppelte verwerfen. Ein fehlender Effekt ist tolerierbar. Der TV berechnet daraus keinen Spielstand. Beim Sessionwechsel Abos schließen und Puffer leeren.

Phase 0 enthält Verträge, Status und Cursor. Es gibt noch keinen Adapter oder laufenden Server.

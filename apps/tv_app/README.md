# Dartex TV

Die TV-App ist eine reine Anzeige. Sie zeigt die Dartscheibe im Eco-Modus und animiert ein Feld, wenn ein neuer freigegebener Match-Snapshot eintrifft. Sie verändert und berechnet keinen Spielstand. Vor der Kopplung zeigt sie einen kurzlebigen Code. Nach Eingabe in der iPad-App wartet sie auf echte Match-Snapshots; es werden keine Beispielwürfe angezeigt.

Wenn die Root-`.env` vorhanden ist, initialisiert die App Supabase und meldet das Gerät anonym im Hintergrund an. Das blockiert die Anzeige nicht. Start auf einem verbundenen Android-Gerät:

```powershell
.\scripts\dev.ps1 tv -Device GERAETE_ID
```

Ein Debug-APK-Build übernimmt dieselbe öffentliche Supabase-Konfiguration:

```powershell
.\scripts\dev.ps1 apk
```

Nach dem Matchstart wechselt die Anzeige zum Spielmodus mit Spielerwerten, aktueller Aufnahme und Finish-Vorschlag. Die Scheibe zeigt bis zu drei Darts. Bei einem Spielerwechsel bleibt die vorherige Aufnahme bis zur nächsten Eingabe sichtbar. Die Grafik kennt das eingegebene Trefferfeld. Die genaue Position eines Darts innerhalb des Feldes wird grafisch angenähert.

Vor der ersten Kopplung muss die Migration `supabase/migrations/20261229200000_tv_pairing.sql` im Supabase SQL Editor ausgeführt sein. Am iPad unter **TV** den angezeigten Code eingeben. Die Datenübertragung beginnt mit dem nächsten lokal gespeicherten Matchstand. Die Kopplung läuft nach 12 Stunden ab; für weitere TVs jeweils neu koppeln.

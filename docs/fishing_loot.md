# Schatzangeln

`art/fishing/Fisch.aseprite` enthält elf einzelne 32×32-Motive. Sie wurden als
`art/fishing/fishing_treasure_icons.png` exportiert. Jeder Frame ist ein eigener
Fang mit eigenem Inventar-Eintrag und Sprite. Die Spielwerte stehen zentral in
`scripts/fishing_loot.gd`. Nach Änderungen an der Aseprite-Datei den Export
mit `python3 tools/export_fishing_aseprite.py` erneuern.

Vom Boot aus **CAST** drücken, auf **BISS!** warten und innerhalb von 1,7 Sekunden
erneut **CAST** drücken. Nur ein erfolgreicher Einholvorgang rollt Beute. Ein
verpasster Biss verbraucht keine Fangchance und erhöht die Pechsträhne nicht.
Die schwarze Angelschnur verbindet Boot und Schwimmer. **CAST** holt den
Schwimmer jederzeit ohne Beute ein, auch vor dem Biss oder danach.

| Fang | Kategorie | Basis-Chance | Verkaufswert |
| --- | --- | ---: | ---: |
| Nebelhecht | Fisch | 36 % | 8 |
| Sonnenflosse | Fisch | 21 % | 16 |
| Grauschlund | Fisch | 12,5 % | 35 |
| Mondrochen | Fisch | 6,5 % | 85 |
| Versunkener Stiefel | Gerümpel | 9 % | 2 |
| Sonnendublone | Schatz | 5,5 % | 70 |
| Tiefenkristall | Schatz | 4,5 % | 120 |
| Gezeitenkern | Schatz | 2,5 % | 240 |
| Wrackfragment | Schatz | 1,3 % | 400 |
| Kapitänsschlüssel | Legendärer Schatz | 1 % | 1200 |
| Nebelauge | Mythischer Schatz | 0,2 % | 5000 |

Die Basis-Schatzchance beträgt 15 %. Alle 25 **erfolgreichen** Fänge erhöhen
sie um 0,5 Prozentpunkte, maximal um 5 Punkte. `water_better` gibt weitere
5 Prozentpunkte. Auf beiden Wasser-Ebenen erscheinen rotierende Strudel-
Hotspots mit dem Motiv aus `art/fishing/Hotspot.aseprite`. Auf kleinen Seen
erscheint durch den Mindestabstand nur einer. Der Strudel zieht das Boot
leicht zur Mitte und dreht es seitlich. Nach Änderungen am Motiv das PNG mit
`python3 tools/export_hotspot_aseprite.py` erneuern. Ein Wurf in
den Kreis bekommt **+10 Prozentpunkte Schatzchance** und
einen schnelleren Biss (2,5–4,5 statt 4–7 Sekunden nach dem Auswurf). Die Hotspots halten
75–105 Sekunden, wechseln dann nach kurzer Pause ihren Ort und suchen nur
bemalte Wasser-Tiles, bevorzugt in der Nähe des Spielers. Der Bonus zählt,
wenn der **Schwimmer im Kreis** landet. Diese Boni verschieben nur die Chance
auf den Schatzpool;
die relativen Gewichte innerhalb des Pools bleiben gleich. Nach 24 Fängen ohne
Schatz ist der nächste erfolgreiche Fang garantiert ein Schatz. Nach 99 Fängen
ohne legendären oder mythischen Schatz ist der nächste garantiert einer von
beiden (Gewichtung 5:1). Die Zähler werden im Spielstand gespeichert.

Alle Fänge erscheinen im Inventar, sind stapelbar und über die Verkaufsseite
verkaufbar. Der Fang erscheint beim Einholen kurz als kleines Symbol mit Namen
und Seltenheitsfarbe über dem Schwimmer.

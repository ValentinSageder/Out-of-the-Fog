# Weizenfelder bauen

## SpriteCook-Variante

`res://scenes/World/growing_wheat_spritecook.tscn` ist die alternative,
malbare Ebene mit SpriteCook-Weizen. Sie nutzt ebenfalls 16×16-Tiles,
60 Sekunden pro Wachstumsstufe und dieselben Kollisionen nur an erhöhten
Rändern. Die ursprüngliche Szene und Grafik bleiben unverändert.

`wheat_tile_spritecook.png` ist der fertige 512×512-Atlas; die aktive
Fläche liegt unverändert bei 400×112 Pixeln. `wheat_spritecook_preview.png`
ist lediglich die dreifach vergrößerte Vorschau, kein Tilesheet.
SpriteCook erzeugte einzelne Pflanzen als Vorlage. Diese wurden pixelweise
nachbearbeitet: acht Farben, harte Transparenz, durchgehende Halme und
versetzte Ährenkörner. `wheat_plants_16.png` enthält vier 16×16-Pflanzen.
Nur die Wurzeln werden an Erdflächen ausgerichtet; die Ähren bleiben ganz
und dürfen darüber vor Gras sichtbar sein. An niedrigen Rändern wird der
untere Halm verkürzt, nicht die Ähre abgeschnitten. Der Boden darunter stammt
unverändert aus der ersten Originalstufe. Der frühere Maskenversuch ist ersetzt.
Neu erstellen mit `tools/build_wheat_plants.gd`. Die Vorschau unterstützt
`--spritecook --capture-wheat` als Godot-Benutzerargumente.
Asset-IDs und Prüfsummen stehen in `spritecook-assets.json`.

## Original-Variante

Ziehe `res://scenes/World/growing_wheat.tscn` in deine Map. Falls Godot die
Bearbeitung sperrt: Rechtsklick auf die Instanz → **Make Local / Lokal machen**.
Wähle `GrowingWheat` und male mit dem TileMap-Werkzeug im 16×16-Raster.

Die Palette enthält ausschließlich die erste Version aus deinem PNG.
Im Terrain-Werkzeug gibt es **Feld** und **Erhoehtes Beet** für zusammenhängende
Flächen. Zusätzliche schmale Randteile lassen sich direkt im Atlas auswählen.
Die Vorlage enthält Außenkanten, aber keine eigenen inneren Eckteile; für
saubere Ergebnisse zunächst rechteckige Flächen ab 3×3 Tiles malen und
schmale/konkave Übergänge gegebenenfalls manuell setzen.

Flache Acker-Tiles und die grüne Beetmitte sind begehbar. Nur die erhöhten
Erd-/Beetränder besitzen Kollision auf World-Layer 1, passend zum Spieler.
Godot-Debug → **Visible Collision Shapes** zeigt diese beim Testen.

Im Inspector regelt **Seconds Per Stage** die Wachstumszeit (Standard: 60 s).
Die fünf Bildversionen folgen aufeinander; nach 240 s bleibt das Feld reif.
Wachstum läuft nur im Spiel und pausiert mit der Szene. Jede Ebene hat eine
eigene Ressource zur Laufzeit. **Growth Enabled** hält das Wachstum an.
Ein neuer Szenenstart beginnt wieder bei den gemalten Tiles; eine dauerhafte
Speicherung ist nicht enthalten.

Wenn du eine eigene TileMapLayer anlegst, weise ihr sowohl
`wheat_tileset.tres` als auch `scripts/growing_wheat_layer.gd` zu:
Das TileSet allein hat Kollision, aber kein zeitgesteuertes Wachstum.

`res://scenes/tests/wheat_growth_preview.tscn` zeigt alle verwendbaren Tiles
und zwei größere Beispiel-Felder. Mit F6 starten: dort dauert jede Stufe 2 s.

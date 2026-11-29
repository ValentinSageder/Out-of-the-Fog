# Wasser-Tiles verwenden

## Waterbetter.png in der Hauptmap

In `res://scenes/World/World.tscn` die Ebene **water_better** auswählen und
die neuen 16×16-Tiles malen. Sie verwendet `res://art/fishing/Waterbetter.png`.
Die bisher bemalte Ebene **water** bleibt erhalten. Auch auf **water_better**
sieht man im Editor nur das erste Animationsbild; im Spiel wechseln die drei
Bildgruppen alle 0,4 Sekunden. Wasser-Tiles auf beiden Ebenen lösen automatisch
Boot und Angelsteuerung aus. Die Terrain- und Kollisionsregeln sind identisch.

Neu erstellen: `tools/build_water_tileset.gd` mit dem Benutzerargument
`--better-water` ausführen. Das Ergebnis ist
`res://art/tilesets/better_water_tileset.tres`.

## Originale Water.png in der Hauptmap

In `res://scenes/World/World.tscn` die Ebene **water** auswählen und im
TileMap-Werkzeug malen. Sie verwendet `res://art/fishing/Water.png` im
16×16-Raster mit den originalen Farben. Die Ebene
liegt über dem Boden sowie unter Klippen und Objekten.

Im Atlas wird nur die erste 96×128-Bildgruppe angeboten; die zwei weiteren
Gruppen sind Animationsbilder. Im Spiel wechseln die Tiles alle 0,4 Sekunden.
Die Angelcharaktere und Bobber gehören nicht zur Terrain-Palette.

Für Wasserflächen im Terrain-Werkzeug **Wasser** wählen, für begehbare
Inselflächen **Erhoehtes Ufer**. Rechteckige Flächen ab 3×3 Tiles haben
passende Außenkanten; spezielle innere Eckteile sind in der Grafik nicht
vorhanden. Zusätzliche Randstücke lassen sich einzeln im Atlas auswählen.
Wasser blockiert die Bewegung; bei erhöhten Ufern bleibt die Mitte begehbar.
Beim Befahren eines Wasser-Tiles wechselt der Spieler automatisch in das Boot.
Der Joystick beziehungsweise die Richtungstasten steuern dann mit Anfahr- und
Bremsweg. Der Angriffsbutton wirft die Angel aus; Sprint und Dash entfallen.
Am Ufer steigt der Spieler automatisch wieder aus. Die Wasser-Kollision liegt
dafür auf dem eigenen Physik-Layer 5.

Für weitere Maps gibt es `res://scenes/World/original_water.tscn` und
`res://art/tilesets/original_water_tileset.tres`. Das originale TileSet lässt
sich mit dem Godot-Skript `tools/build_water_tileset.gd` und dem
Benutzerargument `--original-water` neu erstellen.

## Bestehende Variante mit gedämpften Farben

`res://scenes/World/animated_water.tscn` als Instanz in die Map ziehen und
bei Bedarf **Make Local / Lokal machen**. Die `AnimatedWater`-Ebene im
TileMap-Werkzeug mit 16×16-Tiles bemalen. Es gibt die Terrains **Wasser**
und **Erhoehtes Ufer** sowie zusätzliche Randteile im Atlas.

Die erste der drei Bildgruppen ist die Editor-Palette. Im Spiel wechseln
alle gemalten Tiles durch die drei Originalbilder. **Seconds Per Frame**
steuert die Geschwindigkeit; Standard ist 0,4 Sekunden. **Animation Enabled**
pausiert das Wasser. Die Animation hält auch bei pausiertem Gameplay an.

Wasser-Tiles sind auf World-Layer 1 blockiert. Bei den erhöhten grünen Ufern
blockieren nur die Ränder; die grüne Mitte bleibt begehbar. Die Vorlage hat
Außenkanten, aber keine speziellen inneren Eckteile. Für automatisch
verbundene Terrains zunächst rechteckige Flächen ab 3×3 Tiles verwenden.

`res://art/tilesets/water_tile.png` ist eine unveränderte Kopie von `Wasser.png`.
Die aktive Grafik umfasst drei Gruppen von je 96×128 Pixeln oben links.
Das aktive `water_tile_polished.png` verwendet gedämpftes Blau und wenige
Pixelreflexe; Ufer, Transparenz und Raster stammen exakt aus der Vorlage.
Neu erstellen mit `tools/polish_water_tile.gd` und danach
`tools/build_water_tileset.gd`.
`res://scenes/tests/water_tileset_preview.tscn` zeigt alle Tiles und zwei
Beispiel-Flächen im Spiel. `water_preview.png` ist ein Screenshot zur Ansicht,
kein Tilesheet.

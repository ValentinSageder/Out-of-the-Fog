# Fishing-Assets

`art/fishing/Water.png` enthält das Wasserterrain und die Angel-Animationen.

Die Runtime-Komponenten liegen in `scenes/fishing_bobber.tscn` und
`scenes/fishing_character.tscn`.

## Bobber

Die sechs 16×16-Bobberframes beginnen bei `(288, 16)` und liegen mit 16 Pixeln
Abstand nebeneinander. Darüber liegen fünf Rufzeichenframes ab `(288, 0)`.

- `cast`: Nur Bobberframe 0 mit Haken während des Wurfbogens.
- `float`: Nach der Landung wiederholen sich die Bobberframes 1, 2, 4, 5, 2.
- `submerged`: Beim Biss zeigt der Bobber den blauen Frame 3.
- `alert`: Während des Fangfensters laufen die fünf Rufzeichenframes oberhalb
  des untergetauchten Bobbers in einer Schleife.

Der Wurf startet über `FishingBobber.cast()`. Nach dem Flug schaltet `land()`
auf Schwimmen um; `trigger_catch()` zeigt beim Biss die Rufzeichen. Wird der
Biss verpasst, bringt `end_bite()` den Bobber zurück zum Schwimmen. Eine schwarze
Linie verbindet ihn bis zum Einholen mit dem Boot; CAST kann ihn jederzeit
zurückholen.

## Fischer

Die drei 42×48-Frames pro Richtung liegen in diesen Sheet-Bereichen:

- Front: `(0, 128)` — drei Frames, ruhig (`2,5 FPS`).
- Seite: `(0, 192)` — drei Frames, ruhig (`2 FPS`), horizontal spiegelbar.
- Hinten: `(0, 240)` — ein Frame, bleibt stehen.

Beim Auswurf hält der Fischer kurz inne und holt aus; danach fliegt der
Schwimmer in einem Bogen ins Wasser. Die Wasseranimation selbst bleibt
unverändert.

Die grünen 2×2-Inseln im Wasser stoßen das Boot bei Kontakt zurück. Das gilt
für beide Wasser-Tilesets und auch für später auf die Map gesetzte Inseln.

## Fortschritt und Begegnungen

Erfolgreiche Fänge geben Fishing-XP; seltenere Fische, Schätze und geangelte
Gegner geben mehr XP. Level und XP werden im Spielstand gespeichert und stehen
während der Bootsfahrt über dem Fischer. Die Biss-Wartezeit nähert sich mit
jedem Fishing-Level exponentiell drei Sekunden an und unterschreitet diese
Grenze nie. Hotspots verkürzen die Grundwartezeit und erhöhen die Chance auf
einen geangelten Gegner.

Ab Fishing-Level 1 kann ein Wasserschleim erscheinen, ab Level 8 ein
Sturmschleim und ab Level 18 ein Tiefenschleim. Diese Gegner erscheinen am
Schwimmer und können in Bootsreichweite mit der Angriffstaste bekämpft werden.
Unabhängig davon spawnen auf der Hauptmap normale Slimes nur auf freien Zellen
des `grass.png`-Tilesets, mit Abstand zum Spieler und einer Populationsgrenze.

Das einzelne 16×16-Fallback-Itemquadrat liegt oben rechts bei `(368, 0)` und
kann über `FishingBobber.get_default_item_grid_texture()` verwendet werden.

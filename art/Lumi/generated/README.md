# Lumi Pixelart

Das Produktions-Spritesheet `lumi_spritesheet.png` besteht aus 48×48-Pixel-Frames in einem 4×4-Raster.

| Zeile | Animation | Frames | FPS |
| --- | --- | ---: | ---: |
| 1 | `idle_front` | 4 | 4 |
| 2 | `walk_front` | 4 | 6 |
| 3 | `walk_back` | 4 | 6 |
| 4 | `walk_side` | 4 | 6 |

Das Angriffssheet `lumi_attack_spritesheet.png` verwendet dasselbe Raster und dieselbe Fußlinie.

| Zeile | Animation | Lore-Funktion | Frames | FPS |
| --- | --- | --- | ---: | ---: |
| 1 | `attack_front` | Lichtfaden nach vorne | 4 | 9 |
| 2 | `attack_back` | Lichtfaden nach hinten | 4 | 9 |
| 3 | `attack_side` | Lichtfaden seitlich | 4 | 9 |
| 4 | `cast_golden_light` | Lumis Echo / Goldenes Licht | 4 | 7 |

Für Bewegung und Angriffe nach links aktiviert `scripts/lumi.gd` automatisch `AnimatedSprite2D.flip_h`. Die gleichnamigen PNG-Streifen enthalten jeweils eine einzelne Animation. `lumi_frames.tres` ist die fertig konfigurierte Godot-Ressource, `scenes/World/Lumi.tscn` die vollständige Begleiterszene.

## Implementierung in der Lore

Lumi erscheint im zweiten Rift-Bossraum, dem **Engpass des ewigen Nebels**, zunächst gefesselt. Nach allen zehn gelösten Nebelrätseln wird sie befreit und kämpft gegen den namenlosen Verräter. Ihre Fähigkeiten sind bewusst Licht- und Echo-Magie, keine Elementarmagie:

- **Lichtfaden:** gerichteter Gold-/Cyan-Angriff.
- **Lumis Echo:** Flächenwelle gegen Gegner.
- **Goldenes Licht:** heilt Necron und schädigt nahe Feinde.

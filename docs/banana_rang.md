# Banana Rang

Die Grafik liegt unter `art/weapons/banana_rang.png` und enthält vier 32×32-
Frames.

Die wiederverwendbare Szene ist `scenes/banana_rang.tscn`.

```gdscript
var rang := preload("res://scenes/banana_rang.tscn").instantiate()
rang.global_position = global_position
get_tree().current_scene.add_child(rang)
rang.launch(self, facing_direction, current_attack)
```

Der Banana Rang ist eine Ultra-Rare-Waffe aus dem Game of Mysteries. Er wird
über das Waffenrad ausgerüstet. Jede vorhandene Kopie erlaubt einen weiteren
gleichzeitig fliegenden Rang; während diese unterwegs sind, kann man auf das
Schwert wechseln und normal angreifen.

Der Hinflug nutzt `outbound_damage`. Am Endpunkt bleibt der Rang vier Sekunden
stehen und verursacht dort alle 0,5 Sekunden DPS mit dem normalen Schaden.
Danach kommt er zum Spieler zurück und verwendet `outbound_damage * 2`.
Jedes Ziel kann pro Hin- bzw. Rückflug einmal getroffen werden. Die Rotation
läuft mit sechs Umdrehungen pro Sekunde; die vier Spriteframes animieren
zusätzlich.

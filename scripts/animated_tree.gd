extends AnimatedSprite2D

## Reusable tree using the player-authored tree_with_shadow sheet.
## `air` loops softly; call play_fall() when a tree should be knocked down.

@export var starts_fallen := false
@export var fall_once_on_ready := false

func _ready() -> void:
	animation_finished.connect(_on_animation_finished)
	if starts_fallen:
		animation = &"fallen"
		stop()
	else:
		play(&"air")
	if fall_once_on_ready:
		call_deferred("play_fall")

func play_fall() -> void:
	if starts_fallen or animation == &"fall":
		return
	play(&"fall")

func reset_to_air() -> void:
	starts_fallen = false
	play(&"air")

func _on_animation_finished() -> void:
	if animation == &"fall":
		starts_fallen = true
		animation = &"fallen"
		stop()

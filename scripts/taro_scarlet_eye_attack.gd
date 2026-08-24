extends Node2D

## Animated eye apparition. The parent rotates it into the attack direction.

const LIFETIME := 0.34
const SCARLET_ATLAS := preload("res://scripts/scarlet_taro_atlas.gd")

var _elapsed := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	z_as_relative = false
	z_index = 180
	_sprite = Sprite2D.new()
	SCARLET_ATLAS.configure_pixel_sprite(_sprite, 0, 1)
	_sprite.scale = Vector2(0.55, 0.55)
	add_child(_sprite)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	var progress := clampf(_elapsed / LIFETIME, 0.0, 1.0)
	var frame := clampi(int(progress * 5.0), 0, 4)
	_sprite.texture = SCARLET_ATLAS.texture_at(frame, 1)
	_sprite.position.x = lerpf(8.0, 54.0, ease(progress, -1.4))
	_sprite.modulate.a = 1.0 - smoothstep(0.72, 1.0, progress)

extends Node2D

const SCARLET_ATLAS := preload("res://scripts/scarlet_taro_atlas.gd")

var _elapsed := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	z_index = 3
	_sprite = Sprite2D.new()
	SCARLET_ATLAS.configure_pixel_sprite(_sprite, 0, 3)
	_sprite.scale = Vector2(0.48, 0.48)
	add_child(_sprite)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 3.0:
		queue_free()
		return
	var frame := mini(2, int(_elapsed / 0.14))
	if _elapsed > 0.42:
		frame = 1 + (int(_elapsed * 7.0) % 2)
	_sprite.texture = SCARLET_ATLAS.texture_at(frame, 3)
	_sprite.rotation = sin(_elapsed * 4.0) * 0.035
	_sprite.modulate.a = 1.0 - smoothstep(2.35, 3.0, _elapsed)

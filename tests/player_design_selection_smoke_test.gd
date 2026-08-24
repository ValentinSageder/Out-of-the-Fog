extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	var sprite := player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	assert(sprite != null, "Player has no AnimatedSprite2D")
	var classic_frames := sprite.sprite_frames
	var classic_scale := sprite.scale
	player.call("_capture_classic_player_design")

	global.player_design_mode = global.PLAYER_DESIGN_LORE
	player.set("player_class_id", "tank")
	player.call("_apply_class_player_design")
	assert(sprite.sprite_frames != classic_frames, "Lore mode did not replace the classic frames")
	assert(sprite.sprite_frames.get_frame_count(&"front_walk") == 6, "Lore walk animation is incomplete")
	var lore_texture := sprite.sprite_frames.get_frame_texture(&"front_idle", 0)
	assert(lore_texture != null and lore_texture.get_size() == Vector2(256, 256), "Lore frame is not isolated to 256x256")

	global.player_design_mode = global.PLAYER_DESIGN_CLASSIC
	player.call("_apply_class_player_design")
	assert(sprite.sprite_frames == classic_frames, "Classic mode did not restore the original frames")
	assert(sprite.scale == classic_scale, "Classic mode did not restore the original scale")

	player.free()
	print("player_design_selection_smoke_test: PASS")
	get_tree().quit()

extends Node

const ELECTRO_SLIME_SCENE := preload("res://scenes/Enemies/electro_slime.tscn")

func _ready() -> void:
	var electro_slime := ELECTRO_SLIME_SCENE.instantiate()
	add_child(electro_slime)
	await get_tree().process_frame
	assert(bool(electro_slime.get_meta("electro_slime", false)), "Electro Slime is not marked correctly")
	var sprite := electro_slime.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var source_frame := sprite.sprite_frames.get_frame_texture(&"Idle", 0) as AtlasTexture
	assert(source_frame != null and source_frame.atlas.get_size() == Vector2(896.0, 32.0), "Electro Slime should use all 28 source frames")
	var expected_ranges := {
		&"Idle": Vector2i(0, 7),
		&"walk_front": Vector2i(0, 7),
		&"walk_side": Vector2i(7, 8),
		&"walk_back": Vector2i(15, 7),
		&"attack": Vector2i(0, 7),
		&"death": Vector2i(22, 6),
	}
	for animation_name in expected_ranges:
		var expected: Vector2i = expected_ranges[animation_name]
		assert(sprite.sprite_frames.has_animation(animation_name), "Missing Electro Slime animation %s" % animation_name)
		assert(sprite.sprite_frames.get_frame_count(animation_name) == expected.y, "Wrong frame count for %s" % animation_name)
		for frame_index in range(expected.y):
			var frame := sprite.sprite_frames.get_frame_texture(animation_name, frame_index) as AtlasTexture
			assert(frame != null, "Missing atlas frame in %s" % animation_name)
			assert(frame.region.position == Vector2(float(expected.x + frame_index) * 32.0, 0.0), "Wrong source frame in %s" % animation_name)
	assert(sprite.sprite_frames.get_animation_loop(&"death") == false, "Death animation must not loop")
	electro_slime._play_walk_animation(Vector2.DOWN)
	assert(sprite.animation == &"walk_front", "Downward movement should face front")
	electro_slime._play_walk_animation(Vector2.LEFT)
	assert(sprite.animation == &"walk_side" and not sprite.flip_h, "Leftward movement should use side animation")
	electro_slime._play_walk_animation(Vector2.RIGHT)
	assert(sprite.animation == &"walk_side" and sprite.flip_h, "Rightward movement should mirror side animation")
	electro_slime._play_walk_animation(Vector2.UP)
	assert(sprite.animation == &"walk_back" and not sprite.flip_h, "Upward movement should face back without mirroring")
	electro_slime._play_walk_animation(Vector2.RIGHT)
	electro_slime._play_idle_animation()
	assert(sprite.animation == &"Idle" and not sprite.flip_h, "Idle should return to an unmirrored front view")
	electro_slime._on_died(null)
	assert(sprite.animation == &"death", "Death should play its own animation")
	print("IOS_ELECTRO_SLIME_SPRITE_SMOKE_TEST_OK")
	get_tree().quit(0)

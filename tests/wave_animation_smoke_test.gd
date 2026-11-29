extends Node

const WAVE_SCENE := preload("res://scenes/wave.tscn")
const EXPECTED_FRAME_X := [0.0, 32.0, 64.0, 96.0, 64.0, 32.0]

func _ready() -> void:
	var wave := WAVE_SCENE.instantiate()
	add_child(wave)
	var sprite := wave.get_node("AnimatedSprite2D") as AnimatedSprite2D
	assert(sprite != null, "Wave scene has no AnimatedSprite2D")
	assert(sprite.autoplay == &"default", "Wave animation does not autoplay")
	assert(sprite.sprite_frames.get_animation_loop(&"default"), "Wave animation does not loop")
	assert(is_equal_approx(sprite.sprite_frames.get_animation_speed(&"default"), 10.0), "Wave animation is not using the Aseprite timing")
	assert(sprite.sprite_frames.get_frame_count(&"default") == EXPECTED_FRAME_X.size(), "Wave animation does not contain six playback frames")
	for frame_index in range(EXPECTED_FRAME_X.size()):
		var frame := sprite.sprite_frames.get_frame_texture(&"default", frame_index) as AtlasTexture
		assert(frame != null, "Wave playback frame %d is not an atlas frame" % frame_index)
		assert(is_equal_approx(frame.region.position.x, EXPECTED_FRAME_X[frame_index]), "Wave playback order is wrong at frame %d" % frame_index)
	print("WAVE_ANIMATION_SMOKE_TEST_OK")
	get_tree().quit(0)

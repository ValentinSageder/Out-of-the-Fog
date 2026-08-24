extends SceneTree

const CLASS_PLAYER_DESIGNS := preload("res://scripts/class_player_designs.gd")
const CLASS_IDS := ["berserk", "healer", "mage", "tank"]
const REQUIRED_ANIMATIONS := [
	&"front_idle", &"side_idle", &"back_idle",
	&"front_walk", &"side_walk", &"back_walk",
	&"front_attack", &"side_attack", &"back_attack",
]

func _initialize() -> void:
	for class_id in CLASS_IDS:
		var frames: SpriteFrames = CLASS_PLAYER_DESIGNS.build_sprite_frames(class_id)
		assert(frames != null, "%s has no SpriteFrames" % class_id)
		for animation_name in REQUIRED_ANIMATIONS:
			assert(frames.has_animation(animation_name), "%s misses %s" % [class_id, animation_name])
			assert(frames.get_frame_count(animation_name) == 6, "%s/%s must have six frames" % [class_id, animation_name])
			var texture := frames.get_frame_texture(animation_name, 0)
			assert(texture != null, "%s/%s has no texture" % [class_id, animation_name])
			assert(texture.get_size() == Vector2(256, 256), "%s/%s is not isolated to 256x256" % [class_id, animation_name])
		assert(CLASS_PLAYER_DESIGNS.get_visual_scale(class_id) > 0.0, "%s has invalid scale" % class_id)
	print("class_player_designs_smoke_test: PASS")
	quit()

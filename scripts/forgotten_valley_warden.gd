extends "res://scripts/vampire_rift_boss.gd"

## Taro T5, a player-sized boss guarding the house in the Forgotten Valley.

const WARDEN_SHEET := preload("res://art/Bosses/forgotten_valley_warden.png")
const WARDEN_CELL_SIZE := Vector2(48.0, 48.0)


func _ready() -> void:
	boss_tier = 1
	super._ready()
	_apply_warden_visual_profile()


func _install_vampire_frames() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_warden_row(frames, &"Idle", 11, 3, 4.0, true)
	_add_warden_row(frames, &"walk_front", 12, 3, 6.0, true)
	_add_warden_row(frames, &"walk_back", 13, 4, 6.0, true)
	_add_warden_row(frames, &"walk_side", 14, 6, 7.0, true)
	_add_warden_row(frames, &"attack", 17, 4, 11.0, false)
	_add_warden_row(frames, &"death", 19, 4, 7.0, false)
	sprite.sprite_frames = frames
	sprite.animation = &"Idle"


func _add_warden_row(
	frames: SpriteFrames,
	animation_name: StringName,
	row: int,
	frame_count: int,
	fps: float,
	looped: bool
) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looped)
	for column in range(frame_count):
		var frame := AtlasTexture.new()
		frame.atlas = WARDEN_SHEET
		frame.region = Rect2(Vector2(float(column) * WARDEN_CELL_SIZE.x, float(row) * WARDEN_CELL_SIZE.y), WARDEN_CELL_SIZE)
		frame.filter_clip = true
		frames.add_frame(animation_name, frame)


func _apply_warden_visual_profile() -> void:
	var sprite := _get_anim_sprite()
	if sprite != null:
		sprite.scale = Vector2.ONE
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE
		# Keep the player-sized sprite readable while testing it among the tall trees.
		sprite.z_as_relative = false
		sprite.z_index = 6
		_play_idle_animation()
	_resize_collision("CollisionShape2D", 6.0)
	_resize_collision("enemy_hitbox/CollisionShape2D", 28.0)
	_resize_collision("detection_area/CollisionShape2D", 430.0)


func _update_boss_labels() -> void:
	if _boss_label != null:
		_boss_label.text = "TARO T5"
	if _phase_label != null:
		_phase_label.text = "FORGOTTEN VALLEY  |  PHASE %d/3" % _phase

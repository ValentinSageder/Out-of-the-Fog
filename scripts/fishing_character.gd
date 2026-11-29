class_name FishingCharacter
extends Node2D

## Fishing-specific actor animations from the lower rows of Water.png.
## The back view has one frame because the hands/lever are hidden from that angle.

const WATER_SHEET := preload("res://art/fishing/Water.png")
const FRAME_SIZE := Vector2i(42, 48)
const FRONT_ORIGIN := Vector2i(0, 128)
const SIDE_ORIGIN := Vector2i(0, 192)
const BACK_ORIGIN := Vector2i(0, 240)

const FRONT_SPEED := 2.5
const SIDE_SPEED := 2.0

enum Facing {
	FRONT,
	SIDE,
	BACK,
}

@export var facing: Facing = Facing.FRONT
@export var side_flip := false

var _sprite: AnimatedSprite2D
var _cast_motion_active := false
var _cast_tween: Tween
var _bump_tween: Tween

func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "FishingCharacterSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = _make_sprite_frames()
	add_child(_sprite)
	set_facing(facing, side_flip)

func set_facing(new_facing: Facing, flip_side := false) -> void:
	facing = new_facing
	side_flip = flip_side
	if _sprite == null:
		return
	_sprite.flip_h = facing == Facing.SIDE and side_flip
	if _cast_motion_active:
		_sprite.stop()
		_sprite.animation = [&"front", &"side", &"back"][int(facing)]
		_sprite.frame = 0
		return
	match facing:
		Facing.FRONT:
			_play_or_hold(&"front", FRONT_SPEED)
		Facing.SIDE:
			_play_or_hold(&"side", SIDE_SPEED)
		Facing.BACK:
			_sprite.stop()
			_sprite.animation = &"back"
			_sprite.frame = 0

func play_fishing_motion(moving := true) -> void:
	if _sprite == null or _cast_motion_active:
		return
	if facing == Facing.BACK:
		_sprite.stop()
		_sprite.frame = 0
		return
	if moving:
		_sprite.play(&"front" if facing == Facing.FRONT else &"side")
	else:
		_sprite.stop()
		_sprite.frame = 1

func play_cast_motion() -> void:
	if _sprite == null:
		return
	if _cast_tween != null and _cast_tween.is_running():
		_cast_tween.kill()
	_cast_motion_active = true
	_sprite.stop()
	_sprite.frame = 0
	_sprite.scale = Vector2.ONE
	_cast_tween = create_tween()
	_cast_tween.tween_property(_sprite, "scale", Vector2(0.94, 1.06), 0.14).set_trans(Tween.TRANS_SINE)
	_cast_tween.tween_callback(func() -> void:
		if facing != Facing.BACK:
			_sprite.frame = 2
	)
	_cast_tween.tween_property(_sprite, "scale", Vector2(1.09, 0.93), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cast_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)
	await _cast_tween.finished
	_cast_motion_active = false
	_sprite.frame = 1 if facing != Facing.BACK else 0

func play_water_grass_bump(normal: Vector2) -> void:
	if _bump_tween != null and _bump_tween.is_running():
		_bump_tween.kill()
	rotation = 0.0
	scale = Vector2.ONE
	_bump_tween = create_tween()
	_bump_tween.tween_property(self, "rotation", 0.08 * signf(normal.x), 0.08).set_trans(Tween.TRANS_SINE)
	_bump_tween.parallel().tween_property(self, "scale", Vector2(1.06, 0.94), 0.08)
	_bump_tween.tween_property(self, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	_bump_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.18)

func get_sprite() -> AnimatedSprite2D:
	return _sprite

func _play_or_hold(animation_name: StringName, speed: float) -> void:
	_sprite.animation = animation_name
	_sprite.speed_scale = 1.0
	_sprite.play()

func _make_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_animation(frames, &"front", FRONT_ORIGIN, 3, FRONT_SPEED)
	_add_animation(frames, &"side", SIDE_ORIGIN, 3, SIDE_SPEED)
	_add_animation(frames, &"back", BACK_ORIGIN, 1, 1.0)
	return frames

func _add_animation(
	frames: SpriteFrames,
	animation_name: StringName,
	origin: Vector2i,
	frame_count: int,
	speed: float
) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, frame_count > 1)
	for frame_index in range(frame_count):
		var texture := AtlasTexture.new()
		texture.atlas = WATER_SHEET
		texture.region = Rect2(
			origin.x + frame_index * FRAME_SIZE.x,
			origin.y,
			FRAME_SIZE.x,
			FRAME_SIZE.y
		)
		frames.add_frame(animation_name, texture)

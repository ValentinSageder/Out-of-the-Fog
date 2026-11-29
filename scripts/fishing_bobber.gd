class_name FishingBobber
extends Node2D

## Water.png's lower row contains the casting, floating, and submerged bobber.
## The fish approach and catch prompt are handled by BoatTravel.

signal cast_started
signal cast_finished
signal catch_started
signal catch_finished

const WATER_SHEET := preload("res://art/fishing/Water.png")
const FRAME_SIZE := Vector2i(16, 16)
const FRAME_ORIGIN_X := 288
const BOBBER_ROW_Y := 16
const DEFAULT_ITEM_GRID_REGION := Rect2(368, 0, 16, 16)

@export_range(0.05, 1.0, 0.01, "or_greater", "suffix:s") var float_frame_duration := 0.18
@export var bobber_scale := Vector2(2.0, 2.0)

var _bobber_sprite: AnimatedSprite2D
var _state := &"idle"

func _ready() -> void:
	_build_sprites()
	_set_floating()

func cast() -> void:
	if _bobber_sprite == null:
		return
	_state = &"casting"
	_bobber_sprite.animation = &"cast"
	_bobber_sprite.frame = 0
	_bobber_sprite.stop()
	cast_started.emit()

func land() -> void:
	if _state != &"casting":
		return
	_set_floating()
	cast_finished.emit()

func trigger_catch() -> void:
	if _bobber_sprite == null or _state == &"catching":
		return
	_state = &"catching"
	_bobber_sprite.animation = &"submerged"
	_bobber_sprite.frame = 0
	_bobber_sprite.stop()
	catch_started.emit()

func end_bite() -> void:
	if _state != &"catching":
		return
	_set_floating()
	catch_finished.emit()

func is_resting() -> bool:
	return _state == &"idle"

func is_casting() -> bool:
	return _state == &"casting"

func is_catching() -> bool:
	return _state == &"catching"

func get_default_item_grid_texture() -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = WATER_SHEET
	texture.region = DEFAULT_ITEM_GRID_REGION
	return texture

func _build_sprites() -> void:
	_bobber_sprite = AnimatedSprite2D.new()
	_bobber_sprite.name = "Bobber"
	_bobber_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bobber_sprite.scale = bobber_scale
	_bobber_sprite.sprite_frames = _make_bobber_frames()
	add_child(_bobber_sprite)

func _make_bobber_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"cast")
	frames.set_animation_loop(&"cast", false)
	frames.add_frame(&"cast", _frame_texture(0, BOBBER_ROW_Y))

	frames.add_animation(&"float")
	frames.set_animation_speed(&"float", 1.0 / float_frame_duration)
	frames.set_animation_loop(&"float", true)
	# The resting bobber and its widening ripples. Frame 3 is the blue,
	# submerged bobber and belongs only to the bite state.
	for frame_index in [1, 2, 4, 5, 2]:
		frames.add_frame(&"float", _frame_texture(frame_index, BOBBER_ROW_Y))

	frames.add_animation(&"submerged")
	frames.set_animation_loop(&"submerged", false)
	frames.add_frame(&"submerged", _frame_texture(3, BOBBER_ROW_Y))
	return frames

func _frame_texture(frame_index: int, row_y: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = WATER_SHEET
	texture.region = Rect2(
		FRAME_ORIGIN_X + frame_index * FRAME_SIZE.x,
		row_y,
		FRAME_SIZE.x,
		FRAME_SIZE.y
	)
	return texture

func _set_floating() -> void:
	if _bobber_sprite == null:
		return
	_state = &"idle"
	_bobber_sprite.animation = &"float"
	_bobber_sprite.frame = 0
	_bobber_sprite.play()
